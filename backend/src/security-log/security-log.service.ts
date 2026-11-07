import { Injectable } from '@nestjs/common';
import type { security_event_type } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';

@Injectable()
export class SecurityLogService {
  constructor(private readonly prisma: PrismaService) {}

  async record(
    type: security_event_type,
    actorUserId: string | null,
    targetUserId: string | null,
  ): Promise<void> {
    await this.prisma.securityEvent.create({ data: { type, actorUserId, targetUserId } });
  }
}
