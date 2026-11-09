import { Injectable, Logger, type OnApplicationBootstrap, type OnModuleDestroy } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { PhotoStore } from './photo-store';

const DAY = 24 * 3600_000;
/** Điểm vị trí chi tiết giữ 30 ngày (spec FR-016). */
const POINT_DAYS = 30;
/** Ảnh tới nơi giữ 12 tháng. */
const PHOTO_DAYS = 365;

/** Xóa dữ liệu vị trí và ảnh hết hạn; lượt chạy vẫn giữ km và các mốc giờ (nguyên tắc VII). */
@Injectable()
export class RetentionService implements OnApplicationBootstrap, OnModuleDestroy {
  private readonly logger = new Logger(RetentionService.name);
  private timer?: NodeJS.Timeout;

  constructor(
    private readonly prisma: PrismaService,
    private readonly photos: PhotoStore,
  ) {}

  onApplicationBootstrap(): void {
    void this.purge();
    this.timer = setInterval(() => void this.purge(), DAY);
    this.timer.unref();
  }

  onModuleDestroy(): void {
    if (this.timer) clearInterval(this.timer);
  }

  async purge(now = new Date()): Promise<void> {
    try {
      await this.prisma.runPoint.deleteMany({ where: { recordedAt: { lt: new Date(now.getTime() - POINT_DAYS * DAY) } } });
      const expired = await this.prisma.runPhoto.findMany({
        where: { createdAt: { lt: new Date(now.getTime() - PHOTO_DAYS * DAY) } },
        select: { runId: true, fileName: true },
      });
      for (const photo of expired) {
        await this.photos.remove(photo.fileName);
        await this.prisma.runPhoto.delete({ where: { runId: photo.runId } });
      }
    } catch (error) {
      this.logger.error(`Không dọn được dữ liệu hết hạn: ${String(error)}`);
    }
  }
}
