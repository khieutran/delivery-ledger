import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { toCourierOrder } from '../courier-orders/dto/courier-order.dto';
import type { Order, OrderEvent, OrderItem, Prisma } from '../generated/prisma/client';
import { orderCode } from '../orders/dto/order-response.dto';
import { PrismaService } from '../prisma/prisma.service';

const HELD = ['ASSIGNED', 'CONTACTED'] as const;
const STOP_VIEW = {
  items: true,
  events: {
    where: { type: { in: ['CONTACT_SUCCEEDED', 'CONTACT_FAILED'] } },
    orderBy: [{ recordedAt: 'asc' }, { createdAt: 'asc' }],
  },
} satisfies Prisma.OrderInclude;

type Stop = Order & { items: OrderItem[]; events: OrderEvent[] };

const routeStale = () =>
  new ApiError(409, 'ROUTE_STALE', 'Đơn trong ngày đã thay đổi, tải lại tuyến rồi chốt lại');
const notCourier = () => new ApiError(400, 'VALIDATION_ERROR', 'Chỉ xem được tuyến của nhân viên giao hàng');

function dayDate(day: string): Date {
  return new Date(`${day}T00:00:00.000Z`);
}

/** Thứ tự mặc định: giờ cúng tăng dần, cùng giờ theo số đơn, không giờ đứng cuối. */
function byTime(a: Order, b: Order): number {
  if (a.ceremonyTime && b.ceremonyTime && a.ceremonyTime !== b.ceremonyTime) {
    return a.ceremonyTime.localeCompare(b.ceremonyTime);
  }
  if (a.ceremonyTime && !b.ceremonyTime) return -1;
  if (!a.ceremonyTime && b.ceremonyTime) return 1;
  return a.number - b.number;
}

/** Chen đơn mới vào sau đơn cuối có giờ nhỏ hơn hoặc bằng; không có giờ thì đứng cuối. */
function insertByTime(route: Stop[], stop: Stop): Stop[] {
  if (!stop.ceremonyTime) return [...route, stop];
  let at = 0;
  route.forEach((other, index) => {
    if (other.ceremonyTime && other.ceremonyTime <= stop.ceremonyTime!) at = index + 1;
  });
  return [...route.slice(0, at), stop, ...route.slice(at)];
}

@Injectable()
export class RoutesService {
  constructor(private readonly prisma: PrismaService) {}

  async forCourier(courierId: string, day: string) {
    const [settings, stops, saved] = await Promise.all([
      this.prisma.companySettings.upsert({ where: { id: 1 }, create: { id: 1 }, update: {} }),
      this.prisma.order.findMany({
        where: { assigneeId: courierId, status: { in: [...HELD] }, ceremonyDate: dayDate(day) },
        include: STOP_VIEW,
      }),
      this.prisma.route.findUnique({ where: { courierId_day: { courierId, day: dayDate(day) } } }),
    ]);
    const byId = new Map(stops.map((stop) => [stop.id, stop]));
    let ordered: Stop[];
    const reasons: string[] = [];
    if (!saved) {
      ordered = [...stops].sort(byTime);
    } else {
      ordered = saved.orderIds.flatMap((id) => (byId.has(id) ? [byId.get(id)!] : []));
      const fresh = stops.filter((stop) => !saved.orderIds.includes(stop.id)).sort(byTime);
      for (const stop of fresh) ordered = insertByTime(ordered, stop);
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
      status: !saved ? 'UNCONFIRMED' : reasons.length ? 'NEEDS_RECONFIRM' : 'CONFIRMED',
      confirmedAt: saved?.confirmedAt.toISOString() ?? null,
      reasons,
      stops: ordered.map(toCourierOrder),
    };
  }

  /** Chốt đúng thứ tự gửi lên; tập đơn phải trùng khớp tập đơn đang giữ trong ngày. */
  async confirm(courierId: string, day: string, orderIds: string[]) {
    const held = await this.prisma.order.findMany({
      where: { assigneeId: courierId, status: { in: [...HELD] }, ceremonyDate: dayDate(day) },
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
