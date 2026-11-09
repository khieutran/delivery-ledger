import { Injectable } from '@nestjs/common';
import { createHash, randomBytes } from 'node:crypto';
import type { client_app, User } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';

const HOUR_MS = 60 * 60 * 1000;
const INACTIVITY_LIMIT_MS: Record<client_app, number> = {
  ADMIN_WEB: 12 * HOUR_MS,
  COURIER_APP: 30 * 24 * HOUR_MS,
};

export interface ActiveSession {
  id: string;
  userId: string;
  app: client_app;
  user: User;
}

function hashToken(token: string): string {
  return createHash('sha256').update(token).digest('hex');
}

@Injectable()
export class SessionService {
  constructor(private readonly prisma: PrismaService) {}

  /** Trả mã phiên một lần. Cơ sở dữ liệu chỉ giữ SHA-256 của mã. */
  async createSession(userId: string, app: client_app): Promise<string> {
    const token = randomBytes(32).toString('base64url');
    await this.prisma.session.create({ data: { userId, app, tokenHash: hashToken(token) } });
    return token;
  }

  async findActiveSession(token: string): Promise<ActiveSession | null> {
    const session = await this.prisma.session.findUnique({
      where: { tokenHash: hashToken(token) },
      include: { user: true },
    });
    if (!session || session.revokedAt || !session.user.isActive) return null;

    const idleMs = Date.now() - session.lastUsedAt.getTime();
    if (idleMs > INACTIVITY_LIMIT_MS[session.app]) return null;

    await this.prisma.session.update({ where: { id: session.id }, data: { lastUsedAt: new Date() } });
    return { id: session.id, userId: session.userId, app: session.app, user: session.user };
  }

  /** Id của phiên ứng với mã, dùng để gắn máy nhận thông báo vào phiên. */
  async sessionId(token: string): Promise<string | null> {
    const session = await this.prisma.session.findUnique({ where: { tokenHash: hashToken(token) }, select: { id: true } });
    return session?.id ?? null;
  }

  async revokeSession(token: string): Promise<void> {
    await this.prisma.session.updateMany({
      where: { tokenHash: hashToken(token), revokedAt: null },
      data: { revokedAt: new Date() },
    });
    await this.dropRevokedDevices({ tokenHash: hashToken(token) });
  }

  async revokeUserSessions(userId: string, exceptToken?: string): Promise<void> {
    await this.prisma.session.updateMany({
      where: {
        userId,
        revokedAt: null,
        ...(exceptToken ? { tokenHash: { not: hashToken(exceptToken) } } : {}),
      },
      data: { revokedAt: new Date() },
    });
    await this.dropRevokedDevices({ userId });
  }

  /** Phiên đã thu hồi thì máy gắn với phiên đó thôi nhận thông báo. */
  private async dropRevokedDevices(where: { tokenHash?: string; userId?: string }): Promise<void> {
    await this.prisma.device.deleteMany({ where: { session: { ...where, revokedAt: { not: null } } } });
  }
}
