import { Injectable } from '@nestjs/common';
import type { Prisma } from '../generated/prisma/client';
import { PERSON } from '../orders/dto/order-response.dto';
import { PrismaService } from '../prisma/prisma.service';
import { toRate } from './dto/wage.dto';
import { vnTodayText, type WageRateInput } from './dto/wage-rate.dto';

type RateWithAuthor = Prisma.WageRateGetPayload<{ include: { createdBy: typeof PERSON } }>;

const toRateView = (rate: RateWithAuthor) => ({
  ...toRate(rate),
  createdBy: rate.createdBy,
  createdAt: rate.createdAt.toISOString(),
});

/** Bảng giá công giao (specs/011 US5): chỉ thêm dòng mới, không sửa; mức áp dụng theo ngày hiệu lực. */
@Injectable()
export class WageRatesService {
  constructor(private readonly prisma: PrismaService) {}

  async list() {
    const rates = await this.prisma.wageRate.findMany({
      include: { createdBy: PERSON },
      orderBy: [{ effectiveFrom: 'desc' }, { createdAt: 'desc' }],
      take: 200,
    });
    const today = new Date(`${vnTodayText()}T00:00:00.000Z`);
    // Cùng thứ tự với WagesService: ngày hiệu lực lớn nhất không sau hôm nay, cùng ngày thì dòng tạo sau thắng.
    const current = rates.find((rate) => rate.effectiveFrom <= today) ?? null;
    return { current: current ? toRateView(current) : null, history: rates.map(toRateView) };
  }

  async create(input: WageRateInput, actorId: string) {
    const rate = await this.prisma.wageRate.create({
      data: { ...input, effectiveFrom: new Date(`${input.effectiveFrom}T00:00:00.000Z`), createdById: actorId },
      include: { createdBy: PERSON },
    });
    return toRateView(rate);
  }
}
