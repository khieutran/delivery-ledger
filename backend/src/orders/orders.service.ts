import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { asObject, UUID } from '../common/input';
import type { Prisma, Run, RunPhoto } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { type OrderInput, parseOrderInput } from './dto/order-input.dto';
import type { OrderQuery } from './dto/order-query.dto';
import { createOrder, ensureCatalogRefs, itemRows, orderData } from './order-writer';
import { numberFromCode, orderCode, PERSON, toOrderDetail, toOrderSummary } from './dto/order-response.dto';
import { snapshotColumn, takeSnapshot, withItemDiff } from './standard-snapshot';
import { orderCancelled, orderChanged } from '../notifications/messages';
import { NotificationsService } from '../notifications/notifications.service';
import { recordEvents } from './order-events';
import { LIVE_RUN, toRun } from '../runs/dto/run.dto';
import { RunsService } from '../runs/runs.service';
import { SchedulesService } from '../schedules/schedules.service';
import { lateOf, lateSql } from './late';
import { dueOf, toCompletion } from '../completions/dto/completion.dto';
import { toManagerWage } from '../earnings/dto/wage.dto';

/** Đơn đang trong tay nhân viên: thay đổi hay hủy thì phải báo cho người đó. */
const HELD: readonly string[] = ['ASSIGNED', 'CONTACTED', 'ON_THE_WAY', 'ARRIVED'];

export const orderNotFound = () => new ApiError(404, 'NOT_FOUND', 'Không tìm thấy đơn');
const orderLocked = () => new ApiError(409, 'ORDER_LOCKED', 'Đơn đã hủy, không sửa được');
const orderCompleted = () =>
  new ApiError(409, 'ORDER_COMPLETED', 'Đơn đã hoàn thành, không sửa hay hủy được (đã tính tiền)');

/** Đọc đơn kèm người giữ. */
const WITH_ASSIGNEE = { assignee: PERSON, returnedBy: PERSON, runs: LIVE_RUN } satisfies Prisma.OrderInclude;
/** Dòng danh sách của quản lý: thêm thanh toán, công, ca và số phiếu để đối soát (Phase 6). */
const LIST_ROW = {
  ...WITH_ASSIGNEE,
  completion: { include: { reconciliation: { select: { number: true } } } },
  wage: { select: { totalVnd: true, shiftId: true } },
} satisfies Prisma.OrderInclude;
/** Đọc đủ một đơn: hàng hóa, người giữ, lịch sử mới nhất trước. */
const DETAIL = {
  items: true,
  completion: { include: { photos: true, reconciliation: { select: { id: true, number: true } } } },
  wage: { include: { rate: true, shift: { select: { id: true, closedAt: true } } } },
  assignee: PERSON,
  returnedBy: PERSON,
  runs: LIVE_RUN,
  events: {
    include: { actor: PERSON, fromAssignee: PERSON, toAssignee: PERSON },
    orderBy: [{ recordedAt: 'desc' }, { createdAt: 'desc' }],
  },
} satisfies Prisma.OrderInclude;

/** Lượt chạy và trạng thái trễ gắn vào đơn quản lý xem (Phase 5). */
function tracking(
  order: { status: string; ceremonyDate: Date; ceremonyTime: string | null; runs: (Run & { photo: RunPhoto | null })[] },
  lateMinutes: number,
  now: Date,
) {
  const run = order.runs[0] ?? null;
  return { run: run ? toRun(run) : null, ...lateOf(order, run?.arrivedAt, lateMinutes, now) };
}

function day(value: string): Date {
  return new Date(`${value}T00:00:00.000Z`);
}

@Injectable()
export class OrdersService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notifications: NotificationsService,
    private readonly runs: RunsService,
    private readonly schedules: SchedulesService,
  ) {}

  /** Bộ lọc chung, trừ quận/huyện để còn đếm số đơn theo từng quận. */
  private baseWhere(query: OrderQuery): Prisma.OrderWhereInput {
    const where: Prisma.OrderWhereInput = {};
    if (query.from || query.to) {
      where.ceremonyDate = {
        ...(query.from ? { gte: day(query.from) } : {}),
        ...(query.to ? { lte: day(query.to) } : {}),
      };
    }
    if (query.status) where.status = query.status;
    if (query.assignee) where.assigneeId = query.assignee === 'none' ? null : query.assignee;
    if (query.returned !== undefined) where.returnedById = query.returned ? { not: null } : null;
    if (query.reconciled !== undefined) {
      where.completion = { is: { reconciliationId: query.reconciled ? { not: null } : null } };
    }
    if (query.q) {
      const number = numberFromCode(query.q);
      where.OR = [
        { customerName: { contains: query.q, mode: 'insensitive' } },
        { phones: { has: query.q.replace(/[\s.-]/g, '') } },
        ...(number === null ? [] : [{ number }]),
      ];
    }
    return where;
  }

  private orderBy(query: OrderQuery): Prisma.OrderOrderByWithRelationInput[] {
    const byDate: Prisma.OrderOrderByWithRelationInput[] = [
      { ceremonyDate: query.sort === 'date' ? query.order : 'asc' },
      { ceremonyTime: { sort: 'asc', nulls: 'last' } },
      { number: 'asc' },
    ];
    if (query.sort === 'district') return [{ district: query.order }, ...byDate];
    if (query.sort === 'price') return [{ priceVnd: query.order }, ...byDate];
    return byDate;
  }

  /** Ngưỡng cảnh báo trễ hiện tại (phút trước giờ hẹn). */
  private async lateMinutes(): Promise<number> {
    const settings = await this.prisma.companySettings.findUnique({ where: { id: 1 }, select: { lateMinutes: true } });
    return settings?.lateMinutes ?? 30;
  }

  async list(query: OrderQuery) {
    const lateMinutes = await this.lateMinutes();
    let base = this.baseWhere(query);
    if (query.late) {
      const late = await this.prisma.$queryRaw<{ id: string }[]>`SELECT id FROM orders WHERE ${lateSql(lateMinutes)}`;
      base = { ...base, id: { in: late.map((row) => row.id) } };
    }
    const where = query.districts.length ? { ...base, district: { in: query.districts } } : base;
    const now = new Date();
    const [orders, counts] = await Promise.all([
      this.prisma.order.findMany({ where, orderBy: this.orderBy(query), include: LIST_ROW }),
      this.prisma.order.groupBy({
        by: ['district'],
        where: base,
        _count: { _all: true },
      }),
    ]);
    return {
      items: orders.map((order) => ({
        ...toOrderSummary(order),
        ...tracking(order, lateMinutes, now),
        completion: order.completion
          ? {
              completedAt: order.completion.completedAt.toISOString(),
              method: order.completion.method,
              cashVnd: order.completion.cashVnd,
              transferVnd: order.completion.transferVnd,
              note: order.completion.note,
            }
          : null,
        wageVnd: order.wage?.totalVnd ?? null,
        shiftId: order.wage?.shiftId ?? null,
        reconciliationNumber: order.completion?.reconciliation?.number ?? null,
      })),
      total: orders.length,
      districtCounts: Object.fromEntries(counts.map((row) => [row.district, row._count._all])),
    };
  }

  async get(id: string) {
    if (!UUID.test(id)) throw orderNotFound();
    const order = await this.prisma.order.findUnique({ where: { id }, include: DETAIL });
    if (!order) throw orderNotFound();
    const detail = toOrderDetail(order);
    return {
      ...detail,
      ...withItemDiff(order.standardItems, detail.items),
      ...tracking(order, await this.lateMinutes(), new Date()),
      dueVnd: order.completion ? order.completion.dueVnd : dueOf(order),
      completion: order.completion ? toCompletion(order.completion) : null,
      wage: order.wage ? toManagerWage(order.wage) : null,
      shift: order.wage?.shift ? { id: order.wage.shift.id, closedAt: order.wage.shift.closedAt.toISOString() } : null,
      reconciliation: order.completion?.reconciliation ?? null,
    };
  }

  async create(input: OrderInput, createdById: string) {
    const order = await this.prisma.$transaction(async (tx) => {
      await ensureCatalogRefs(tx, [input]);
      return createOrder(tx, input, createdById);
    });
    return this.get(order.id);
  }

  /** Sửa từng phần: ghép với dữ liệu đang có rồi kiểm tra lại toàn bộ đơn. */
  async update(id: string, body: unknown, actorId: string) {
    const changes = asObject(body);
    const current = await this.openOrder(id);
    const merged = parseOrderInput({
      ...toOrderDetail(current),
      packageId: current.packageId,
      templateId: current.templateId,
      ...changes,
    });
    const held = HELD.includes(current.status);
    const notificationIds = await this.prisma.$transaction(async (tx) => {
      await ensureCatalogRefs(tx, [merged]);
      if (changes.items !== undefined) {
        await tx.orderItem.deleteMany({ where: { orderId: id } });
        await tx.orderItem.createMany({
          data: itemRows(merged).map((item) => ({ ...item, orderId: id })),
        });
      }
      // Đổi gói thì chụp lại hàng chuẩn của gói mới; bỏ gói thì không còn so sánh (specs/013 FR-003).
      const standardItems =
        merged.packageId === current.packageId
          ? undefined
          : snapshotColumn(await takeSnapshot(tx, merged.packageId));
      const order = await tx.order.update({ where: { id }, data: { ...orderData(merged), standardItems } });
      // Đơn đang giữ đổi ngày hoặc giờ sang ca người giữ không đăng ký: chặn, không lưu gì (FR-015).
      const moved =
        order.ceremonyDate.getTime() !== current.ceremonyDate.getTime() || order.ceremonyTime !== current.ceremonyTime;
      if (held && moved) await this.schedules.assertCovers(tx, current.assigneeId!, [order], 'update');
      // Nhân viên chỉ cần biết khi ngày, giờ hoặc địa chỉ đổi.
      const changed =
        order.ceremonyDate.getTime() !== current.ceremonyDate.getTime() ||
        order.ceremonyTime !== current.ceremonyTime ||
        order.address !== current.address;
      if (!held || !changed) return [];
      await recordEvents(tx, [{ orderId: id, type: 'DETAILS_CHANGED', actorId }]);
      return [await this.notifications.enqueue(tx, current.assigneeId!, orderChanged(this.ref(order)))];
    });
    this.notifications.dispatch(notificationIds);
    return this.get(id);
  }

  async cancel(id: string, actorId: string) {
    const current = await this.openOrder(id);
    const notificationIds = await this.prisma.$transaction(async (tx) => {
      const order = await tx.order.update({
        where: { id },
        data: { status: 'CANCELLED', returnedById: null, returnedAt: null, returnReason: null },
      });
      await recordEvents(tx, [{ orderId: id, type: 'CANCELLED', actorId, fromAssigneeId: current.assigneeId }]);
      await this.runs.closeOpenRun(tx, id, 'ORDER_CANCELLED');
      if (!HELD.includes(current.status)) return [];
      return [await this.notifications.enqueue(tx, current.assigneeId!, orderCancelled(this.ref(order)))];
    });
    this.notifications.dispatch(notificationIds);
    return this.get(id);
  }

  private ref(order: { id: string; number: number; customerName: string; ceremonyDate: Date }) {
    return {
      id: order.id,
      code: orderCode(order.number),
      customerName: order.customerName,
      ceremonyDate: order.ceremonyDate.toISOString().slice(0, 10),
    };
  }

  /** Đơn đã hủy hoặc đã hoàn thành không sửa hoặc hủy được. */
  private async openOrder(id: string) {
    if (!UUID.test(id)) throw orderNotFound();
    const order = await this.prisma.order.findUnique({
      where: { id },
      include: { items: true },
    });
    if (!order) throw orderNotFound();
    if (order.status === 'CANCELLED') throw orderLocked();
    if (order.status === 'COMPLETED') throw orderCompleted();
    return order;
  }
}
