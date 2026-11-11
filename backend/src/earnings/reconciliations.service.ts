import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { invalidInput, UUID } from '../common/input';
import type { Prisma } from '../generated/prisma/client';
import { recordEvents } from '../orders/order-events';
import { orderCode, PERSON } from '../orders/dto/order-response.dto';
import { PrismaService } from '../prisma/prisma.service';
import type { ReconciliationInput } from './dto/reconciliation.dto';

type Client = Prisma.TransactionClient | PrismaService;

const notCompleted = (orderIds: string[]) =>
  new ApiError(400, 'ORDER_NOT_COMPLETED', 'Có đơn chưa hoàn thành, không đưa vào phiếu được', { orderIds });
const alreadyReconciled = (orderIds: string[]) =>
  new ApiError(409, 'ALREADY_RECONCILED', `${orderIds.length} đơn đã thuộc phiếu khác`, { orderIds });
const notFound = () => new ApiError(404, 'NOT_FOUND', 'Không có phiếu này');

const ORDER_VIEW = {
  completion: true,
  wage: true,
  assignee: PERSON,
} satisfies Prisma.OrderInclude;

const TICKET = {
  createdBy: PERSON,
  completions: { include: { order: { include: ORDER_VIEW } }, orderBy: { completedAt: 'asc' } },
} satisfies Prisma.ReconciliationInclude;

type Ticket = Prisma.ReconciliationGetPayload<{ include: typeof TICKET }>;
type TicketRow = Prisma.ReconciliationGetPayload<{ include: { createdBy: typeof PERSON } }>;

/** Phiếu đối soát (specs/011 R4): quản lý tick đơn hoàn thành rồi tạo một phiếu; tổng do máy chủ cộng. */
@Injectable()
export class ReconciliationsService {
  constructor(private readonly prisma: PrismaService) {}

  /** Đọc các đơn được tick và cộng tổng; mọi đơn phải đã hoàn thành. */
  private async totals(tx: Client, orderIds: string[]) {
    const orders = await tx.order.findMany({ where: { id: { in: orderIds } }, include: ORDER_VIEW });
    const done = orders.filter((order) => order.status === 'COMPLETED' && order.completion);
    if (done.length !== orderIds.length) {
      const ok = new Set(done.map((order) => order.id));
      throw notCompleted(orderIds.filter((id) => !ok.has(id)));
    }
    let cashVnd = 0;
    let transferVnd = 0;
    let transferCount = 0;
    let wageVnd = 0;
    let unshiftedCount = 0;
    for (const order of done) {
      const completion = order.completion!;
      cashVnd += completion.cashVnd;
      transferVnd += completion.transferVnd;
      if (completion.method === 'TRANSFER') transferCount += 1;
      wageVnd += order.wage?.totalVnd ?? 0;
      if (!order.wage?.shiftId) unshiftedCount += 1;
    }
    const alreadyReconciled = orderIds.filter(
      (id) => done.find((order) => order.id === id)!.completion!.reconciliationId !== null,
    );
    return {
      orderCount: done.length,
      cashVnd,
      transferCount,
      transferVnd,
      wageVnd,
      dueVnd: cashVnd - wageVnd,
      unshiftedCount,
      alreadyReconciled,
    };
  }

  preview(orderIds: string[]) {
    return this.totals(this.prisma, orderIds);
  }

  /** Tạo phiếu; gửi lại cùng mã trả phiếu đã có với `created` = false. */
  async create(input: ReconciliationInput, actorId: string) {
    const existing = await this.prisma.reconciliation.findUnique({ where: { id: input.id }, include: TICKET });
    if (existing) return { created: false, ticket: toTicket(existing) };
    const id = await this.prisma.$transaction(async (tx) => {
      // Khóa các bản hoàn thành để hai phiếu tạo cùng lúc không lấy cùng một đơn.
      await tx.$queryRaw`SELECT id FROM order_completions WHERE order_id = ANY(${input.orderIds}::uuid[]) FOR UPDATE`;
      const totals = await this.totals(tx, input.orderIds);
      if (totals.alreadyReconciled.length) throw alreadyReconciled(totals.alreadyReconciled);
      if (input.receivedVnd !== totals.dueVnd && !input.note) {
        throw invalidInput('Tiền thực nhận khác tiền phải nộp, cần ghi chú lý do');
      }
      await tx.reconciliation.create({
        data: {
          id: input.id,
          createdById: actorId,
          orderCount: totals.orderCount,
          cashVnd: totals.cashVnd,
          transferVnd: totals.transferVnd,
          transferCount: totals.transferCount,
          wageVnd: totals.wageVnd,
          dueVnd: totals.dueVnd,
          receivedVnd: input.receivedVnd,
          note: input.note,
        },
      });
      await tx.orderCompletion.updateMany({
        where: { orderId: { in: input.orderIds } },
        data: { reconciliationId: input.id },
      });
      await recordEvents(
        tx,
        input.orderIds.map((orderId) => ({ orderId, type: 'RECONCILED' as const, actorId })),
      );
      return input.id;
    });
    return { created: true, ticket: await this.get(id) };
  }

  async list() {
    const rows = await this.prisma.reconciliation.findMany({
      include: { createdBy: PERSON },
      orderBy: { number: 'desc' },
      take: 200,
    });
    return { items: rows.map(toTicketRow) };
  }

  async get(id: string) {
    if (!UUID.test(id)) throw notFound();
    const ticket = await this.prisma.reconciliation.findUnique({ where: { id }, include: TICKET });
    if (!ticket) throw notFound();
    return toTicket(ticket);
  }
}

function toTicketRow(ticket: TicketRow) {
  return {
    id: ticket.id,
    number: ticket.number,
    createdAt: ticket.createdAt.toISOString(),
    createdBy: ticket.createdBy,
    orderCount: ticket.orderCount,
    cashVnd: ticket.cashVnd,
    transferCount: ticket.transferCount,
    transferVnd: ticket.transferVnd,
    wageVnd: ticket.wageVnd,
    dueVnd: ticket.dueVnd,
    receivedVnd: ticket.receivedVnd,
    note: ticket.note,
  };
}

function toTicket(ticket: Ticket) {
  return {
    ...toTicketRow(ticket),
    orders: ticket.completions.map(({ order, ...completion }) => ({
      id: order.id,
      code: orderCode(order.number),
      customerName: order.customerName,
      ceremonyDate: order.ceremonyDate.toISOString().slice(0, 10),
      courier: order.assignee,
      completedAt: completion.completedAt.toISOString(),
      method: completion.method,
      cashVnd: completion.cashVnd,
      transferVnd: completion.transferVnd,
      wageVnd: order.wage?.totalVnd ?? 0,
    })),
  };
}
