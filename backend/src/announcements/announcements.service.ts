import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { UUID } from '../common/input';
import { announcementPosted } from '../notifications/messages';
import { NotificationsService } from '../notifications/notifications.service';
import { PrismaService } from '../prisma/prisma.service';
import { type AnnouncementInput, toAnnouncementResponse } from './dto/announcement.dto';

const notFound = () => new ApiError(404, 'NOT_FOUND', 'Không tìm thấy thông báo');

/** Thông báo công ty: quản lý đăng, sửa, gỡ; nhân viên đọc (specs/013 US3). */
@Injectable()
export class AnnouncementsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly notifications: NotificationsService,
  ) {}

  /** Còn hiệu lực, mới nhất trước. */
  private live() {
    return this.prisma.announcement.findMany({
      where: { removedAt: null },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
    });
  }

  async list() {
    return (await this.live()).map(toAnnouncementResponse);
  }

  /** Đăng và xếp một thông báo đẩy cho mỗi nhân viên đang hoạt động, trong cùng transaction. */
  async create(authorId: string, input: AnnouncementInput) {
    const { row, ids } = await this.prisma.$transaction(async (tx) => {
      const row = await tx.announcement.create({ data: { ...input, createdById: authorId } });
      const couriers = await tx.user.findMany({ where: { role: 'COURIER', isActive: true }, select: { id: true } });
      const ids: string[] = [];
      for (const courier of couriers) ids.push(await this.notifications.enqueue(tx, courier.id, announcementPosted(row)));
      return { row, ids };
    });
    this.notifications.dispatch(ids);
    return toAnnouncementResponse(row);
  }

  /** Sửa không gửi lại thông báo đẩy. */
  async update(id: string, input: Partial<AnnouncementInput>) {
    await this.findLive(id);
    const row = await this.prisma.announcement.update({ where: { id }, data: { ...input, editedAt: new Date() } });
    return toAnnouncementResponse(row);
  }

  async remove(id: string): Promise<void> {
    await this.findLive(id);
    await this.prisma.announcement.update({ where: { id }, data: { removedAt: new Date() } });
  }

  async forCourier(userId: string) {
    const rows = await this.live();
    const reads = await this.prisma.announcementRead.findMany({
      where: { userId, announcementId: { in: rows.map((row) => row.id) } },
      select: { announcementId: true },
    });
    const read = new Set(reads.map((row) => row.announcementId));
    const items = rows.map((row) => ({ ...toAnnouncementResponse(row), read: read.has(row.id) }));
    return { items, unreadCount: items.filter((item) => !item.read).length };
  }

  /** Đánh dấu đã đọc theo tài khoản; gọi lặp không lỗi. */
  async markRead(userId: string, id: string): Promise<void> {
    await this.findLive(id);
    await this.prisma.announcementRead.upsert({
      where: { announcementId_userId: { announcementId: id, userId } },
      create: { announcementId: id, userId },
      update: {},
    });
  }

  private async findLive(id: string) {
    if (!UUID.test(id)) throw notFound();
    const row = await this.prisma.announcement.findUnique({ where: { id: id.toLowerCase() } });
    if (!row || row.removedAt) throw notFound();
    return row;
  }
}
