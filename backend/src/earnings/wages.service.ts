import { Injectable, type OnModuleInit } from '@nestjs/common';
import { CompletionsService } from '../completions/completions.service';
import type { Prisma } from '../generated/prisma/client';
import { RoutesService } from '../routes/routes.service';
import { RunsService } from '../runs/runs.service';
import { computeWage } from './wage-calculator';

type Tx = Prisma.TransactionClient;

const dayKey = (day: Date) => day.toISOString().slice(0, 10);

/**
 * Công giao của đơn hoàn thành (specs/011 R2). Tính lại cả ngày của nhân viên mỗi khi có đơn hoàn thành
 * hoặc km đổi: đơn đứng đầu tuyến trong các đơn đã hoàn thành nhận mức đơn đầu. Chỉ đơn chưa vào ca được
 * tính lại; đơn trong ca đã chốt giữ nguyên số tiền và nhận ghi chú.
 */
@Injectable()
export class WagesService implements OnModuleInit {
  constructor(
    private readonly routes: RoutesService,
    private readonly completions: CompletionsService,
    private readonly runs: RunsService,
  ) {}

  onModuleInit(): void {
    this.completions.onCompleted((tx, order) => this.recomputeForOrder(tx, order.id, order.assigneeId));
    this.runs.onKmEdited((tx, orderId, actorId) => this.recomputeForOrder(tx, orderId, actorId));
  }

  /** Mức giá áp dụng cho ngày giao [day]: hiệu lực gần nhất không sau ngày đó, cùng ngày thì mức tạo sau. */
  private rateFor(tx: Tx, day: Date) {
    return tx.wageRate.findFirstOrThrow({
      where: { effectiveFrom: { lte: day } },
      orderBy: [{ effectiveFrom: 'desc' }, { createdAt: 'desc' }],
    });
  }

  private async recomputeForOrder(tx: Tx, orderId: string, actorId: string): Promise<void> {
    const order = await tx.order.findUnique({ where: { id: orderId } });
    if (!order || order.status !== 'COMPLETED' || !order.assigneeId) return;
    await this.recomputeDay(tx, order.assigneeId, order.ceremonyDate, actorId);
  }

  async recomputeDay(tx: Tx, courierId: string, day: Date, actorId: string): Promise<void> {
    const completed = await tx.order.findMany({
      where: { assigneeId: courierId, ceremonyDate: day, status: 'COMPLETED' },
      include: {
        wage: true,
        runs: { where: { cancelledAt: null, arrivedAt: { not: null } }, orderBy: { arrivedAt: 'desc' }, take: 1 },
      },
    });
    if (!completed.length) return;
    const route = await this.routes.forCourier(courierId, dayKey(day));
    const rank = new Map(route.stops.map((stop: { id: string }, index: number) => [stop.id, index]));
    const ordered = [...completed].sort(
      (a, b) => (rank.get(a.id) ?? Number.MAX_SAFE_INTEGER) - (rank.get(b.id) ?? Number.MAX_SAFE_INTEGER) || a.number - b.number,
    );
    // Đơn đầu đã nằm trong ca đã chốt thì giữ nguyên, không chuyển sang đơn khác.
    const lockedFirst = ordered.find((order) => order.wage?.shiftId && order.wage.firstOfDay);
    const firstId = lockedFirst?.id ?? ordered[0].id;
    const rate = await this.rateFor(tx, day);

    for (const order of ordered) {
      const run = order.runs[0];
      const meters = run ? (run.editedMeters ?? run.gpsMeters) : null;
      const amounts = computeWage({ firstOfDay: order.id === firstId, meters, rate });
      const current = order.wage;
      const data = {
        firstOfDay: order.id === firstId,
        meters,
        missingKm: amounts.missingKm,
        orderFeeVnd: amounts.orderFeeVnd,
        kmFeeVnd: amounts.kmFeeVnd,
        totalVnd: amounts.totalVnd,
        rateId: current?.shiftId ? current.rateId : rate.id,
      };
      if (!current) {
        await tx.orderWage.create({ data: { orderId: order.id, courierId, day, ...data } });
        continue;
      }
      const changed =
        current.firstOfDay !== data.firstOfDay || current.meters !== data.meters || current.totalVnd !== data.totalVnd;
      if (!changed) continue;
      if (current.shiftId) {
        const note = 'Km hoặc đơn đầu đổi sau khi ca đã chốt; công giữ nguyên';
        if (current.note !== note) await tx.orderWage.update({ where: { orderId: order.id }, data: { note } });
        continue;
      }
      await tx.orderWage.update({ where: { orderId: order.id }, data: { ...data, rateId: rate.id } });
      await tx.orderEvent.create({
        data: {
          orderId: order.id,
          type: 'WAGE_CHANGED',
          actorId,
          note: `${current.totalVnd} → ${data.totalVnd}`,
          recordedAt: new Date(),
        },
      });
    }
  }
}
