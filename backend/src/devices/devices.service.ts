import { Injectable } from '@nestjs/common';
import { SessionService } from '../auth/session.service';
import { PrismaService } from '../prisma/prisma.service';
import type { RegisterDevice } from './dto/register-device.dto';

@Injectable()
export class DevicesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly sessions: SessionService,
  ) {}

  /** Token đã có thì chuyển sang người và phiên đang đăng ký: một máy chỉ nhận thông báo của người đang dùng. */
  async register(userId: string, sessionToken: string, input: RegisterDevice): Promise<void> {
    const sessionId = await this.sessions.sessionId(sessionToken);
    if (!sessionId) return;
    await this.prisma.device.upsert({
      where: { token: input.token },
      create: { token: input.token, platform: input.platform, userId, sessionId },
      update: { platform: input.platform, userId, sessionId },
    });
  }

  /** Chỉ xóa token của chính mình; token không có hoặc của người khác thì bỏ qua. */
  async remove(userId: string, token: string): Promise<void> {
    await this.prisma.device.deleteMany({ where: { token, userId } });
  }
}
