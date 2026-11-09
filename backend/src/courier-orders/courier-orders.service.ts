import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { UUID } from '../common/input';
import type { Prisma } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { toContact, toCourierOrder } from './dto/courier-order.dto';
import type { ContactInput } from './dto/courier-query.dto';

const HELD = ['ASSIGNED', 'CONTACTED'] as const;
const CONTACT_TYPES = ['CONTACT_SUCCEEDED', 'CONTACT_FAILED'] as const;
const orderNotFound = () => new ApiError(404, 'ORDER_NOT_FOUND', 'Đơn không còn được giao cho bạn');
const orderCancelled = () => new ApiError(409, 'ORDER_CANCELLED', 'Đơn đã bị hủy');

const COURIER_VIEW = {
  items: true,
  events: { where: { type: { in: [...CONTACT_TYPES] } }, orderBy: [{ recordedAt: 'asc' }, { createdAt: 'asc' }] },
} satisfies Prisma.OrderInclude;

function day(value: string): Date {
  return new Date(`${value}T00:00:00.000Z`);
}

@Injectable()
export class CourierOrdersService {
  constructor(private readonly prisma: PrismaService) {}

  async list(courierId: string, range: { from: string; to: string }) {
    const orders = await this.prisma.order.findMany({
      where: {
        assigneeId: courierId,
        status: { in: [...HELD] },
        ceremonyDate: { gte: day(range.from), lte: day(range.to) },
      },
      include: COURIER_VIEW,
      orderBy: [{ ceremonyDate: 'asc' }, { ceremonyTime: { sort: 'asc', nulls: 'last' } }, { number: 'asc' }],
    });
    return { items: orders.map(toCourierOrder), serverTime: new Date().toISOString() };
  }

  async get(courierId: string, id: string) {
    if (!UUID.test(id)) throw orderNotFound();
    const order = await this.prisma.order.findFirst({
      where: { id, assigneeId: courierId, status: { in: [...HELD] } },
      include: COURIER_VIEW,
    });
    if (!order) throw orderNotFound();
    return toCourierOrder(order);
  }

  /** Trả đơn về quản lý: đơn về Mới, bỏ người giữ, mang dấu "Bị trả về" kèm lý do. */
  async reject(courierId: string, orderId: string, reason: string) {
    if (!UUID.test(orderId)) throw orderNotFound();
    await this.prisma.$transaction(async (tx) => {
      const order = await tx.order.findUnique({ where: { id: orderId } });
      if (!order || order.assigneeId !== courierId) throw orderNotFound();
      if (order.status === 'CANCELLED') throw orderCancelled();
      if (order.status !== 'ASSIGNED' && order.status !== 'CONTACTED') throw orderNotFound();
      const now = new Date();
      await tx.order.update({
        where: { id: orderId },
        data: {
          status: 'NEW',
          assigneeId: null,
          assignedAt: null,
          failedContactCount: 0,
          returnedById: courierId,
          returnedAt: now,
          returnReason: reason,
        },
      });
      await tx.orderEvent.create({
        data: {
          orderId,
          type: 'REJECTED',
          actorId: courierId,
          fromAssigneeId: courierId,
          note: reason,
          recordedAt: now,
        },
      });
    });
    return { id: orderId, status: 'NEW' as const };
  }

  /** Ghi một lần gọi. Gửi lại cùng `clientId` trả bản cũ, `created` = false. */
  async addContact(courierId: string, orderId: string, input: ContactInput) {
    if (!UUID.test(orderId)) throw orderNotFound();
    const existing = await this.prisma.orderEvent.findUnique({ where: { clientId: input.clientId } });
    if (existing) {
      if (existing.orderId !== orderId || existing.actorId !== courierId) throw orderNotFound();
      return { created: false, contact: toContact(existing) };
    }
    const event = await this.prisma.$transaction(async (tx) => {
      const order = await tx.order.findUnique({ where: { id: orderId } });
      if (!order || order.assigneeId !== courierId) throw orderNotFound();
      if (order.status === 'CANCELLED') throw orderCancelled();
      if (order.status !== 'ASSIGNED' && order.status !== 'CONTACTED') throw orderNotFound();
      const reached = input.result === 'REACHED';
      await tx.order.update({
        where: { id: orderId },
        data: reached ? { status: 'CONTACTED' } : { failedContactCount: { increment: 1 } },
      });
      return tx.orderEvent.create({
        data: {
          orderId,
          type: reached ? 'CONTACT_SUCCEEDED' : 'CONTACT_FAILED',
          actorId: courierId,
          phone: input.phone,
          note: input.note,
          clientId: input.clientId,
          recordedAt: input.recordedAt,
        },
      });
    });
    return { created: true, contact: toContact(event) };
  }
}
