import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import type { Prisma, Shift } from '../generated/prisma/client';
import { orderCode, PERSON } from '../orders/dto/order-response.dto';
import { PrismaService } from '../prisma/prisma.service';

const OPEN = ['CONTACTED', 'ON_THE_WAY', 'ARRIVED'] as const;
const shiftEmpty = () => new ApiError(409, 'SHIFT_EMPTY', 'Chưa có đơn hoàn thành để chốt ca');
const ordersOpen = (count: number) =>
  new ApiError(409, 'SHIFT_ORDERS_OPEN', `Còn ${count} đơn đang giao, hoàn thành hết mới chốt được ca`);

/** Hôm nay theo giờ Việt Nam, dạng ngày (00:00 UTC) như cột ngày giao. */
function vnToday(): Date {
  return new Date(`${new Date(Date.now() + 7 * 3600_000).toISOString().slice(0, 10)}T00:00:00.000Z`);
}

/** Ca làm (specs/011 R3): nhân viên chốt các đơn hoàn thành chưa vào ca khi tab Đang giao đã hết đơn. */
@Injectable()
export class ShiftsService {
  constructor(private readonly prisma: PrismaService) {}

  private openCount(tx: Prisma.TransactionClient | PrismaService, courierId: string) {
    return tx.order.count({
      where: { assigneeId: courierId, status: { in: [...OPEN] }, ceremonyDate: { lte: vnToday() } },
    });
  }

  private async unshifted(tx: Prisma.TransactionClient | PrismaService, courierId: string) {
    const wages = await tx.orderWage.findMany({
      where: { courierId, shiftId: null },
      include: { order: { include: { completion: true } } },
      orderBy: [{ day: 'asc' }, { order: { number: 'asc' } }],
    });
    const orders = wages.map((wage) => ({
      id: wage.orderId,
      code: orderCode(wage.order.number),
      customerName: wage.order.customerName,
      method: wage.order.completion?.method ?? 'NONE',
      cashVnd: wage.order.completion?.cashVnd ?? 0,
      wageVnd: wage.totalVnd,
    }));
    const cashVnd = orders.reduce((sum, order) => sum + order.cashVnd, 0);
    const wageVnd = orders.reduce((sum, order) => sum + order.wageVnd, 0);
    return { orders, cashVnd, wageVnd, dueVnd: cashVnd - wageVnd };
  }

  /** Đơn hoàn thành chưa vào ca và ba tổng do máy chủ tính. */
  async current(courierId: string) {
    return { ...(await this.unshifted(this.prisma, courierId)), openCount: await this.openCount(this.prisma, courierId) };
  }

  private async reconciled(shift: Shift): Promise<boolean> {
    const open = await this.prisma.orderWage.count({
      where: { shiftId: shift.id, order: { completion: { reconciliationId: null } } },
    });
    return open === 0;
  }

  /** Ca đã chốt như app và trang quản lý thấy, kèm trạng thái đối soát. */
  async view(shift: Shift) {
    return {
      id: shift.id,
      closedAt: shift.closedAt.toISOString(),
      orderCount: shift.orderCount,
      cashVnd: shift.cashVnd,
      wageVnd: shift.wageVnd,
      dueVnd: shift.dueVnd,
      reconciled: await this.reconciled(shift),
    };
  }

  /** Chốt ca; gửi lại cùng mã trả ca đã có với `created` = false. */
  async close(courierId: string, id: string) {
    const existing = await this.prisma.shift.findUnique({ where: { id } });
    if (existing) {
      if (existing.courierId !== courierId) throw new ApiError(404, 'SHIFT_NOT_FOUND', 'Không có ca này');
      return { created: false, shift: await this.view(existing) };
    }
    const shift = await this.prisma.$transaction(async (tx) => {
      // Khóa theo nhân viên để hai lần bấm cùng lúc không chốt hai ca cho cùng các đơn.
      await tx.$queryRaw`SELECT id FROM users WHERE id = ${courierId}::uuid FOR UPDATE`;
      const open = await this.openCount(tx, courierId);
      if (open > 0) throw ordersOpen(open);
      const totals = await this.unshifted(tx, courierId);
      if (!totals.orders.length) throw shiftEmpty();
      const created = await tx.shift.create({
        data: {
          id,
          courierId,
          closedAt: new Date(),
          orderCount: totals.orders.length,
          cashVnd: totals.cashVnd,
          wageVnd: totals.wageVnd,
          dueVnd: totals.dueVnd,
        },
      });
      await tx.orderWage.updateMany({
        where: { courierId, shiftId: null, orderId: { in: totals.orders.map((order) => order.id) } },
        data: { shiftId: id },
      });
      return created;
    });
    return { created: true, shift: await this.view(shift) };
  }

  /** Ca đã chốt cho quản lý, lọc theo nhân viên và ngày chốt (giờ Việt Nam), mới nhất trước. */
  async forManager(query: { courierId?: string; from?: string; to?: string }) {
    const closedAt: Prisma.DateTimeFilter = {};
    if (query.from) closedAt.gte = new Date(`${query.from}T00:00:00.000+07:00`);
    if (query.to) closedAt.lt = new Date(new Date(`${query.to}T00:00:00.000+07:00`).getTime() + 86_400_000);
    const shifts = await this.prisma.shift.findMany({
      where: { ...(query.courierId ? { courierId: query.courierId } : {}), closedAt },
      include: { courier: PERSON },
      orderBy: { closedAt: 'desc' },
      take: 200,
    });
    return {
      items: await Promise.all(shifts.map(async (shift) => ({ ...(await this.view(shift)), courier: shift.courier }))),
    };
  }

  async history(courierId: string) {
    const shifts = await this.prisma.shift.findMany({ where: { courierId }, orderBy: { closedAt: 'desc' }, take: 60 });
    return { items: await Promise.all(shifts.map((shift) => this.view(shift))) };
  }
}
