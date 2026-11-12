import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { LIVE_RUN, toCourierOrder } from '../courier-orders/dto/courier-order.dto';
import type { Prisma } from '../generated/prisma/client';
import { orderCode } from '../orders/dto/order-response.dto';
import { lateOf } from '../orders/late';
import { PrismaService } from '../prisma/prisma.service';

/** Tuyến gồm đơn nhân viên đã đồng ý: đã liên hệ, đang tới, đã tới. */
const ON_ROUTE = ['CONTACTED', 'ON_THE_WAY', 'ARRIVED', 'COMPLETED'] as const;
const STOP_VIEW = {
  items: true,
  events: {
    where: { type: { in: ['CONTACT_SUCCEEDED', 'CONTACT_FAILED'] } },
    orderBy: [{ recordedAt: 'asc' }, { createdAt: 'asc' }],
  },
  runs: LIVE_RUN,
  completion: { include: { photos: true } },
  wage: true,
} satisfies Prisma.OrderInclude;

type Stop = Prisma.OrderGetPayload<{ include: typeof STOP_VIEW }>;

const routeStale = () =>
  new ApiError(409, 'ROUTE_STALE', 'Đơn trong ngày đã thay đổi, tải lại tuyến rồi chốt lại');
const notCourier = () => new ApiError(400, 'VALIDATION_ERROR', 'Chỉ xem được tuyến của nhân viên giao hàng');

function dayDate(day: string): Date {
  return new Date(`${day}T00:00:00.000Z`);
}

/** Lúc nhân viên đồng ý: lần ghi Đã gọi được đầu tiên. */
function agreedAt(stop: Stop): number {
  const reached = stop.events.find((event) => event.type === 'CONTACT_SUCCEEDED');
  return reached ? reached.recordedAt.getTime() : Number.MAX_SAFE_INTEGER;
}

/** Thứ tự mặc định: đồng ý trước đứng trước, cùng lúc thì theo số đơn. */
function byAgreement(a: Stop, b: Stop): number {
  return agreedAt(a) - agreedAt(b) || a.number - b.number;
}

@Injectable()
export class RoutesService {
  constructor(private readonly prisma: PrismaService) {}

  async forCourier(courierId: string, day: string) {
    const now = new Date();
    const [settings, stops, saved] = await Promise.all([
      this.prisma.companySettings.upsert({ where: { id: 1 }, create: { id: 1 }, update: {} }),
      this.prisma.order.findMany({
        where: { assigneeId: courierId, status: { in: [...ON_ROUTE] }, ceremonyDate: dayDate(day) },
        include: STOP_VIEW,
      }),
      this.prisma.route.findUnique({ where: { courierId_day: { courierId, day: dayDate(day) } } }),
    ]);
    const byId = new Map(stops.map((stop) => [stop.id, stop]));
    let ordered: Stop[];
    const reasons: string[] = [];
    if (!saved) {
      ordered = [...stops].sort(byAgreement);
    } else {
      ordered = saved.orderIds.flatMap((id) => (byId.has(id) ? [byId.get(id)!] : []));
      // Đơn đồng ý sau lúc chốt nối vào cuối theo lúc đồng ý.
      const fresh = stops.filter((stop) => !saved.orderIds.includes(stop.id)).sort(byAgreement);
      ordered = [...ordered, ...fresh];
      if (fresh.length) reasons.push(`Có ${fresh.length} đơn mới`);
      const gone = saved.orderIds.filter((id) => !byId.has(id));
      if (gone.length) {
        const numbers = await this.prisma.order.findMany({ where: { id: { in: gone } }, select: { number: true } });
        for (const order of numbers) reasons.push(`${orderCode(order.number)} không còn trong tuyến`);
      }
      const changed = await this.prisma.orderEvent.findMany({
        where: { orderId: { in: ordered.map((stop) => stop.id) }, type: 'DETAILS_CHANGED', recordedAt: { gt: saved.confirmedAt } },
        select: { orderId: true },
        distinct: ['orderId'],
      });
      for (const event of changed) reasons.push(`${orderCode(byId.get(event.orderId)!.number)} đổi giờ hoặc địa chỉ`);
    }
    return {
      day,
      company: { name: settings.name, address: settings.address },
      nearMinutes: settings.nearMinutes,
      lateMinutes: settings.lateMinutes,
      status: !saved ? 'UNCONFIRMED' : reasons.length ? 'NEEDS_RECONFIRM' : 'CONFIRMED',
      confirmedAt: saved?.confirmedAt.toISOString() ?? null,
      reasons,
      stops: ordered.map((stop) => ({
        ...toCourierOrder(stop),
        ...lateOf(stop, stop.runs[0]?.arrivedAt, settings.lateMinutes, now),
      })),
    };
  }

  /** Chốt đúng thứ tự gửi lên; tập đơn phải trùng khớp tập đơn đã đồng ý trong ngày. */
  async confirm(courierId: string, day: string, orderIds: string[]) {
    const held = await this.prisma.order.findMany({
      where: { assigneeId: courierId, status: { in: [...ON_ROUTE] }, ceremonyDate: dayDate(day) },
      select: { id: true },
    });
    const current = new Set(held.map((order) => order.id));
    if (current.size !== orderIds.length || !orderIds.every((id) => current.has(id))) throw routeStale();
    await this.prisma.route.upsert({
      where: { courierId_day: { courierId, day: dayDate(day) } },
      create: { courierId, day: dayDate(day), orderIds, confirmedAt: new Date() },
      update: { orderIds, confirmedAt: new Date() },
    });
    return this.forCourier(courierId, day);
  }

  async forManager(courierId: string, day: string) {
    const courier = await this.prisma.user.findUnique({ where: { id: courierId }, select: { role: true } });
    if (!courier || courier.role !== 'COURIER') throw notCourier();
    return this.forCourier(courierId, day);
  }
}
