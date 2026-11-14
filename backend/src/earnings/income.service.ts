import { Injectable } from '@nestjs/common';
import { orderCode } from '../orders/dto/order-response.dto';
import { PrismaService } from '../prisma/prisma.service';
import { ShiftsService } from './shifts.service';

const dateOf = (day: string) => new Date(`${day}T00:00:00.000Z`);
/** Đầu ngày [day] theo giờ Việt Nam. */
const vnStart = (day: string) => new Date(`${day}T00:00:00.000+07:00`);
const dayText = (date: Date) => date.toISOString().slice(0, 10);

function nextMonth(month: string): string {
  const [y, m] = month.split('-').map(Number);
  return m === 12 ? `${y + 1}-01` : `${y}-${String(m + 1).padStart(2, '0')}`;
}

/**
 * Thu nhập của nhân viên theo ngày và tháng (specs/012 R1). Đơn thuộc ngày giao (`order_wages.day`), ca thuộc ngày
 * chốt (giờ Việt Nam). Tháng chỉ cộng đơn đã vào ca đã chốt; đơn chưa chốt ca tính riêng ở phần chờ.
 */
@Injectable()
export class IncomeService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly shifts: ShiftsService,
  ) {}

  private async closedShifts(courierId: string, from: Date, to: Date) {
    const shifts = await this.prisma.shift.findMany({
      where: { courierId, closedAt: { gte: from, lt: to } },
      orderBy: { closedAt: 'desc' },
    });
    return Promise.all(
      shifts.map(async (shift) => {
        const view = await this.shifts.view(shift);
        return {
          id: view.id,
          closedAt: view.closedAt,
          orderCount: view.orderCount,
          wageVnd: view.wageVnd,
          reconciled: view.reconciled,
        };
      }),
    );
  }

  async day(courierId: string, day: string) {
    const wages = await this.prisma.orderWage.findMany({
      where: { courierId, day: dateOf(day) },
      include: { order: { select: { number: true, customerName: true, completion: { select: { completedAt: true } } } } },
    });
    const orders = wages
      .map((wage) => ({
        id: wage.orderId,
        code: orderCode(wage.order.number),
        customerName: wage.order.customerName,
        completedAt: wage.order.completion?.completedAt.toISOString() ?? null,
        firstOfDay: wage.firstOfDay,
        orderFeeVnd: wage.orderFeeVnd,
        kmFeeVnd: wage.kmFeeVnd,
        meters: wage.meters,
        wageVnd: wage.totalVnd,
        closed: wage.shiftId !== null,
      }))
      .sort((a, b) => (a.completedAt ?? '').localeCompare(b.completedAt ?? ''));
    const next = new Date(vnStart(day).getTime() + 86_400_000);
    return {
      day,
      wageVnd: orders.reduce((sum, order) => sum + order.wageVnd, 0),
      pending: orders.some((order) => !order.closed),
      orders,
      shifts: await this.closedShifts(courierId, vnStart(day), next),
    };
  }

  async month(courierId: string, month: string) {
    const wages = await this.prisma.orderWage.findMany({
      where: { courierId, day: { gte: dateOf(`${month}-01`), lt: dateOf(`${nextMonth(month)}-01`) } },
      select: { day: true, orderFeeVnd: true, kmFeeVnd: true, totalVnd: true, shiftId: true },
    });
    const totals = { wageVnd: 0, orderFeeVnd: 0, kmFeeVnd: 0, orderCount: 0 };
    const pending = { orderCount: 0, wageVnd: 0 };
    const status = new Map<string, 'CLOSED' | 'PENDING'>();
    for (const wage of wages) {
      const day = dayText(wage.day);
      if (wage.shiftId) {
        totals.wageVnd += wage.totalVnd;
        totals.orderFeeVnd += wage.orderFeeVnd;
        totals.kmFeeVnd += wage.kmFeeVnd;
        totals.orderCount += 1;
        status.set(day, 'CLOSED');
      } else {
        pending.orderCount += 1;
        pending.wageVnd += wage.totalVnd;
        if (!status.has(day)) status.set(day, 'PENDING');
      }
    }
    const days = [...status.entries()].sort(([a], [b]) => a.localeCompare(b)).map(([day, s]) => ({ day, status: s }));
    return {
      month,
      ...totals,
      dayCount: days.filter((day) => day.status === 'CLOSED').length,
      pending,
      days,
      shifts: await this.closedShifts(courierId, vnStart(`${month}-01`), vnStart(`${nextMonth(month)}-01`)),
    };
  }
}
