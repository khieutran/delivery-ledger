import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { UUID } from '../common/input';
import type { Prisma } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { LIVE_RUN, toContact, toCourierOrder } from './dto/courier-order.dto';
import type { ContactInput } from './dto/courier-query.dto';

/** Đơn nhân viên đang giữ: chờ liên hệ, đã lên tuyến, đang tới, đã tới. */
const HELD = ['ASSIGNED', 'CONTACTED', 'ON_THE_WAY', 'ARRIVED'] as const;
const isHeld = (status: string) => (HELD as readonly string[]).includes(status);
/** Đơn nhân viên thấy trong app: đơn đang giữ và đơn đã hoàn thành (Phase 6). */
const VISIBLE = [...HELD, 'COMPLETED'] as const;
const orderCompleted = () => new ApiError(409, 'ORDER_COMPLETED', 'Đơn đã hoàn thành');
const CONTACT_TYPES = ['CONTACT_SUCCEEDED', 'CONTACT_FAILED'] as const;
const orderNotFound = () => new ApiError(404, 'ORDER_NOT_FOUND', 'Đơn không còn được giao cho bạn');
const orderCancelled = () => new ApiError(409, 'ORDER_CANCELLED', 'Đơn đã bị hủy');
const orderRunning = () =>
  new ApiError(409, 'ORDER_RUNNING', 'Đơn đang chạy hoặc đã tới nơi; hủy xuất phát trước khi trả đơn');

const COURIER_VIEW = {
  items: true,
  events: { where: { type: { in: [...CONTACT_TYPES] } }, orderBy: [{ recordedAt: 'asc' }, { createdAt: 'asc' }] },
  runs: LIVE_RUN,
  completion: { include: { photos: true } },
  wage: true,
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
        status: { in: [...VISIBLE] },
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
      where: { id, assigneeId: courierId, status: { in: [...VISIBLE] } },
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
      if (order.status === 'ON_THE_WAY' || order.status === 'ARRIVED') throw orderRunning();
      if (order.status === 'COMPLETED') throw orderCompleted();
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
      if (!isHeld(order.status)) throw orderNotFound();
      const reached = input.result === 'REACHED';
      // Gọi được chỉ đưa đơn còn chờ liên hệ lên Đã liên hệ, không kéo đơn đang chạy hay đã tới lùi lại.
      if (!reached) {
        await tx.order.update({ where: { id: orderId }, data: { failedContactCount: { increment: 1 } } });
      } else if (order.status === 'ASSIGNED') {
        await tx.order.update({ where: { id: orderId }, data: { status: 'CONTACTED' } });
      }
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
