import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { UUID } from '../common/input';
import type { Prisma } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import type { OrderQuery } from './dto/order-query.dto';
import { numberFromCode, toOrderDetail, toOrderSummary } from './dto/order-response.dto';

export const orderNotFound = () => new ApiError(404, 'NOT_FOUND', 'Không tìm thấy đơn');

function day(value: string): Date {
  return new Date(`${value}T00:00:00.000Z`);
}

@Injectable()
export class OrdersService {
  constructor(private readonly prisma: PrismaService) {}

  /** Bộ lọc chung, trừ quận/huyện để còn đếm số đơn theo từng quận. */
  private baseWhere(query: OrderQuery): Prisma.OrderWhereInput {
    const where: Prisma.OrderWhereInput = {};
    if (query.from || query.to) {
      where.ceremonyDate = { ...(query.from ? { gte: day(query.from) } : {}), ...(query.to ? { lte: day(query.to) } : {}) };
    }
    if (query.status) where.status = query.status;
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

  async list(query: OrderQuery) {
    const base = this.baseWhere(query);
    const where = query.districts.length ? { ...base, district: { in: query.districts } } : base;
    const [orders, counts] = await Promise.all([
      this.prisma.order.findMany({ where, orderBy: this.orderBy(query) }),
      this.prisma.order.groupBy({ by: ['district'], where: base, _count: { _all: true } }),
    ]);
    return {
      items: orders.map(toOrderSummary),
      total: orders.length,
      districtCounts: Object.fromEntries(counts.map((row) => [row.district, row._count._all])),
    };
  }

  async get(id: string) {
    if (!UUID.test(id)) throw orderNotFound();
    const order = await this.prisma.order.findUnique({ where: { id }, include: { items: true } });
    if (!order) throw orderNotFound();
    return toOrderDetail(order);
  }
}
