import { Injectable } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { type SettingsInput, toPaymentAccount, toSettingsResponse } from './dto/settings.dto';

/** Dòng cài đặt duy nhất; migration tạo sẵn, upsert để không phụ thuộc vào dòng đó. */
const ROW = 1;
const WITH_EDITOR = { updatedBy: { select: { id: true, fullName: true } } } as const;

@Injectable()
export class SettingsService {
  constructor(private readonly prisma: PrismaService) {}

  async get() {
    return toSettingsResponse(
      await this.prisma.companySettings.upsert({ where: { id: ROW }, create: { id: ROW }, update: {}, include: WITH_EDITOR }),
    );
  }

  async update(input: SettingsInput, actorId: string) {
    const data = { ...input, updatedById: actorId };
    const saved = await this.prisma.companySettings.upsert({
      where: { id: ROW },
      create: { id: ROW, ...data },
      update: data,
      include: WITH_EDITOR,
    });
    return toSettingsResponse(saved);
  }

  async paymentAccount() {
    const settings = await this.prisma.companySettings.findUnique({ where: { id: ROW } });
    return settings ? toPaymentAccount(settings) : null;
  }
}
