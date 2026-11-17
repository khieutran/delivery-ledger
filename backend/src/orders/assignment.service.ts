import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import type { Order } from '../generated/prisma/client';
import { ordersAssigned, orderUnassigned } from '../notifications/messages';
import { NotificationsService } from '../notifications/notifications.service';
import { PrismaService } from '../prisma/prisma.service';
import { RunsService } from '../runs/runs.service';
import { SchedulesService } from '../schedules/schedules.service';
import { orderCode } from './dto/order-response.dto';
import { recordEvents } from './order-events';

/** Đơn nhân viên đang giữ; đơn Đã tới và Hoàn thành không chia lại hay bỏ chia được. */
const HELD = ['ASSIGNED', 'CONTACTED', 'ON_THE_WAY', 'ARRIVED'] as const;
const assigneeInvalid = () =>
  new ApiError(400, 'ASSIGNEE_INVALID', 'Chỉ chia được cho nhân viên giao hàng đang hoạt động');

type Skip = { id: string; reason: 'CANCELLED' | 'NOT_FOUND' | 'NOT_ASSIGNED' | 'ARRIVED' | 'COMPLETED' };

function isHeld(order: Pick<Order, 'status'>): boolean {
  return (HELD as readonly string[]).includes(order.status);
}

function orderRef(order: Order) {
  return {
    id: order.id,
    code: orderCode(order.number),
    customerName: order.customerName,
    ceremonyDate: order.ceremonyDate.toISOString().slice(0, 10),
  };
}

@Injectable()
export class AssignmentService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notifications: NotificationsService,
    private readonly runs: RunsService,
    private readonly schedules: SchedulesService,
  ) {}

  /**
   * Nhân viên đang hoạt động, kèm số đơn đang giữ trong các ngày đã cho. Có `orderIds` thì kèm nhãn lịch so với các
   * đơn đó (specs/014 US3); không có thì `schedule: null`.
   */
  async assignees(dates: string[], orderIds: string[] = []) {
    const couriers = await this.prisma.user.findMany({
      where: { role: 'COURIER', isActive: true },
      select: { id: true, fullName: true, phone: true },
      orderBy: [{ fullName: 'asc' }, { phone: 'asc' }],
    });
    const counts = await this.prisma.order.groupBy({
      by: ['assigneeId'],
      where: {
        status: { in: [...HELD] },
        assigneeId: { in: couriers.map((courier) => courier.id) },
        ...(dates.length ? { ceremonyDate: { in: dates.map((date) => new Date(`${date}T00:00:00.000Z`)) } } : {}),
      },
      _count: { _all: true },
    });
    const byId = new Map(counts.map((row) => [row.assigneeId, row._count._all]));
    const chosen = orderIds.length
      ? await this.prisma.order.findMany({
          where: { id: { in: orderIds } },
          select: { ceremonyDate: true, ceremonyTime: true },
        })
      : [];
    const labels = orderIds.length
      ? await this.schedules.assigneeLabels(couriers.map((courier) => courier.id), chosen)
      : null;
    return couriers.map((courier) => ({
      ...courier,
      orderCount: byId.get(courier.id) ?? 0,
      schedule: labels?.get(courier.id) ?? null,
    }));
  }

  async assign(orderIds: string[], assigneeId: string, actorId: string) {
    const assignee = await this.prisma.user.findUnique({ where: { id: assigneeId } });
    if (!assignee || assignee.role !== 'COURIER' || !assignee.isActive) throw assigneeInvalid();

    const { result, notificationIds } = await this.prisma.$transaction(async (tx) => {
      const orders = await tx.order.findMany({ where: { id: { in: orderIds } } });
      const byId = new Map(orders.map((order) => [order.id, order]));
      const skipped: Skip[] = [];
      const unchanged: string[] = [];
      const fresh: Order[] = [];
      const moved: Order[] = [];
      for (const id of orderIds) {
        const order = byId.get(id);
        if (!order) skipped.push({ id, reason: 'NOT_FOUND' });
        else if (order.status === 'CANCELLED') skipped.push({ id, reason: 'CANCELLED' });
        else if (order.status === 'COMPLETED') skipped.push({ id, reason: 'COMPLETED' });
        else if (isHeld(order) && order.assigneeId === assigneeId) unchanged.push(id);
        else if (order.status === 'ARRIVED') skipped.push({ id, reason: 'ARRIVED' });
        else if (isHeld(order)) moved.push(order);
        else fresh.push(order);
      }
      const changed = [...fresh, ...moved];
      // Lệch lịch thì không chia đơn nào (FR-013, FR-014).
      await this.schedules.assertCovers(tx, assigneeId, changed);
      for (const order of moved) await this.runs.closeOpenRun(tx, order.id, 'REASSIGNED');
      if (changed.length) {
        await tx.order.updateMany({
          where: { id: { in: changed.map((order) => order.id) }, status: { not: 'CANCELLED' } },
          data: {
            status: 'ASSIGNED',
            assigneeId,
            assignedAt: new Date(),
            failedContactCount: 0,
            returnedById: null,
            returnedAt: null,
            returnReason: null,
          },
        });
      }
      await recordEvents(tx, [
        ...fresh.map((order) => ({ orderId: order.id, type: 'ASSIGNED' as const, actorId, toAssigneeId: assigneeId })),
        ...moved.map((order) => ({
          orderId: order.id,
          type: 'REASSIGNED' as const,
          actorId,
          fromAssigneeId: order.assigneeId,
          toAssigneeId: assigneeId,
        })),
      ]);
      const ids: string[] = [];
      if (changed.length) {
        ids.push(
          await this.notifications.enqueue(
            tx,
            assigneeId,
            ordersAssigned(
              changed.map((order) => ({
                ceremonyDate: order.ceremonyDate.toISOString().slice(0, 10),
                district: order.district,
              })),
            ),
          ),
        );
      }
      for (const order of moved) {
        ids.push(await this.notifications.enqueue(tx, order.assigneeId!, orderUnassigned(orderRef(order))));
      }
      return {
        result: { assigned: changed.map((order) => order.id), unchanged, skipped },
        notificationIds: ids,
      };
    });
    this.notifications.dispatch(notificationIds);
    // Giữ đúng thứ tự quản lý đã chọn.
    result.assigned = orderIds.filter((id) => result.assigned.includes(id));
    return result;
  }

  async unassign(orderIds: string[], actorId: string) {
    const { result, notificationIds } = await this.prisma.$transaction(async (tx) => {
      const orders = await tx.order.findMany({ where: { id: { in: orderIds } } });
      const byId = new Map(orders.map((order) => [order.id, order]));
      const skipped: Skip[] = [];
      const held: Order[] = [];
      for (const id of orderIds) {
        const order = byId.get(id);
        if (!order) skipped.push({ id, reason: 'NOT_FOUND' });
        else if (order.status === 'CANCELLED') skipped.push({ id, reason: 'CANCELLED' });
        else if (order.status === 'COMPLETED') skipped.push({ id, reason: 'COMPLETED' });
        else if (!isHeld(order)) skipped.push({ id, reason: 'NOT_ASSIGNED' });
        else if (order.status === 'ARRIVED') skipped.push({ id, reason: 'ARRIVED' });
        else held.push(order);
      }
      for (const order of held) await this.runs.closeOpenRun(tx, order.id, 'UNASSIGNED');
      if (held.length) {
        await tx.order.updateMany({
          where: { id: { in: held.map((order) => order.id) }, status: { in: [...HELD] } },
          data: { status: 'NEW', assigneeId: null, assignedAt: null, failedContactCount: 0 },
        });
      }
      await recordEvents(
        tx,
        held.map((order) => ({ orderId: order.id, type: 'UNASSIGNED', actorId, fromAssigneeId: order.assigneeId })),
      );
      const ids: string[] = [];
      for (const order of held) {
        ids.push(await this.notifications.enqueue(tx, order.assigneeId!, orderUnassigned(orderRef(order))));
      }
      return { result: { unassigned: held.map((order) => order.id), skipped }, notificationIds: ids };
    });
    this.notifications.dispatch(notificationIds);
    return result;
  }
}
