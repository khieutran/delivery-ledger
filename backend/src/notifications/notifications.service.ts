import { Inject, Injectable, Logger, type OnApplicationBootstrap } from '@nestjs/common';
import type { Prisma } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import type { PushMessage } from './messages';
import { PUSH_SENDER, type PushSender } from './push-sender';

/** Thông báo còn PENDING lâu hơn mức này lúc khởi động được coi là bị bỏ dở và gửi lại. */
const STALE_AFTER_MS = 60_000;

@Injectable()
export class NotificationsService implements OnApplicationBootstrap {
  private readonly logger = new Logger(NotificationsService.name);

  constructor(
    private readonly prisma: PrismaService,
    @Inject(PUSH_SENDER) private readonly sender: PushSender,
  ) {}

  /** Ghi thông báo trong cùng transaction với thay đổi dữ liệu. Gọi `dispatch` sau khi commit. */
  async enqueue(tx: Prisma.TransactionClient, recipientId: string, message: PushMessage): Promise<string> {
    const row = await tx.notification.create({
      data: {
        recipientId,
        kind: message.kind,
        title: message.title,
        body: message.body,
        data: message.data,
      },
      select: { id: true },
    });
    return row.id;
  }

  /** Gửi nền, không chặn request; lỗi chỉ được ghi lại. */
  dispatch(ids: string[]): void {
    if (ids.length === 0) return;
    void this.sendAll(ids).catch((error: unknown) => this.logger.error(error));
  }

  async onApplicationBootstrap(): Promise<void> {
    const stale = await this.prisma.notification.findMany({
      where: { status: 'PENDING', createdAt: { lt: new Date(Date.now() - STALE_AFTER_MS) } },
      select: { id: true },
      orderBy: { createdAt: 'asc' },
    });
    this.dispatch(stale.map((row) => row.id));
  }

  private async sendAll(ids: string[]): Promise<void> {
    for (const id of ids) await this.sendOne(id);
  }

  private async sendOne(id: string): Promise<void> {
    const notification = await this.prisma.notification.findUnique({ where: { id } });
    if (!notification || notification.status !== 'PENDING') return;
    const devices = await this.prisma.device.findMany({
      where: { userId: notification.recipientId, session: { revokedAt: null }, user: { isActive: true } },
      select: { token: true },
    });
    if (devices.length === 0) {
      await this.finish(id, 'FAILED', 'NO_DEVICE');
      return;
    }
    const result = await this.sender.send(
      devices.map((device) => device.token),
      {
        kind: notification.kind,
        title: notification.title,
        body: notification.body,
        data: notification.data as Record<string, string>,
      },
    );
    if (result.deadTokens.length) {
      await this.prisma.device.deleteMany({ where: { token: { in: result.deadTokens } } });
    }
    if (result.delivered > 0) await this.finish(id, this.sender.fake ? 'FAKE' : 'SENT', result.error ?? null);
    else await this.finish(id, 'FAILED', result.error ?? 'NO_VALID_DEVICE');
  }

  private async finish(id: string, status: 'SENT' | 'FAILED' | 'FAKE', error: string | null): Promise<void> {
    await this.prisma.notification.update({ where: { id }, data: { status, error, sentAt: new Date() } });
  }
}
