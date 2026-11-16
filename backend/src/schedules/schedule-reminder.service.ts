import { Inject, Injectable, Logger, type OnApplicationBootstrap, type OnModuleDestroy } from '@nestjs/common';
import { APP_CONFIG, type AppConfig } from '../config/env.validation';
import { scheduleReminder } from '../notifications/messages';
import { NotificationsService } from '../notifications/notifications.service';
import { PrismaService } from '../prisma/prisma.service';
import { ScheduleClock } from './schedule-clock';
import { addDays, todayVn } from './week';

const MINUTE = 60_000;
const VN_OFFSET = 7 * 3600_000;

/**
 * Nhắc đăng ký lịch tuần kế tiếp: Chủ nhật từ 08:00 tới trước 12:00 giờ Việt Nam (lúc khóa thứ Hai), cho nhân viên
 * đang hoạt động chưa gửi lịch tuần đó (specs/014 FR-010, research R8). Chạy lúc khởi động rồi mỗi phút; dòng
 * `schedule_reminders` của tuần đó chặn gửi lần hai, kể cả khi khởi động lại hay hai máy chủ chạy cùng lúc.
 */
@Injectable()
export class ScheduleReminderService implements OnApplicationBootstrap, OnModuleDestroy {
  private readonly logger = new Logger(ScheduleReminderService.name);
  private timer?: NodeJS.Timeout;

  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ScheduleClock,
    private readonly notifications: NotificationsService,
    @Inject(APP_CONFIG) private readonly config: AppConfig,
  ) {}

  /** Chờ lần nhắc đầu xong rồi máy chủ mới nhận request (e2e đếm thông báo ngay sau khi bật). */
  async onApplicationBootstrap(): Promise<void> {
    if (!this.config.scheduleReminders) return;
    await this.remind();
    this.timer = setInterval(() => void this.remind(), MINUTE);
    this.timer.unref();
  }

  onModuleDestroy(): void {
    if (this.timer) clearInterval(this.timer);
  }

  async remind(): Promise<void> {
    try {
      const now = this.clock.now();
      const vn = new Date(now.getTime() + VN_OFFSET);
      if (vn.getUTCDay() !== 0 || vn.getUTCHours() < 8 || vn.getUTCHours() >= 12) return;
      const weekStart = addDays(todayVn(now), 1);
      const ids = await this.prisma.$transaction(async (tx) => {
        const claimed = await tx.scheduleReminder.createMany({
          data: [{ weekStart: new Date(`${weekStart}T00:00:00.000Z`) }],
          skipDuplicates: true,
        });
        if (claimed.count === 0) return [];
        const couriers = await tx.user.findMany({
          where: {
            role: 'COURIER',
            isActive: true,
            workWeeks: { none: { weekStart: new Date(`${weekStart}T00:00:00.000Z`) } },
          },
          select: { id: true },
        });
        const queued: string[] = [];
        for (const courier of couriers) {
          queued.push(await this.notifications.enqueue(tx, courier.id, scheduleReminder(weekStart)));
        }
        return queued;
      });
      if (ids.length) this.logger.log(`Đã nhắc ${ids.length} nhân viên đăng ký lịch tuần ${weekStart}`);
      this.notifications.dispatch(ids);
    } catch (error) {
      this.logger.error(`Không gửi được nhắc đăng ký lịch: ${String(error)}`);
    }
  }
}
