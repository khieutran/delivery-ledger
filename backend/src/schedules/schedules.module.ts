import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { ConfigModule } from '../config/config.module';
import { NotificationsModule } from '../notifications/notifications.module';
import { CourierScheduleController } from './courier-schedule.controller';
import { ScheduleClock } from './schedule-clock';
import { ScheduleReminderService } from './schedule-reminder.service';
import { SchedulesController } from './schedules.controller';
import { SchedulesService } from './schedules.service';

@Module({
  imports: [AuthModule, ConfigModule, NotificationsModule],
  controllers: [CourierScheduleController, SchedulesController],
  providers: [SchedulesService, ScheduleClock, ScheduleReminderService],
  exports: [SchedulesService],
})
export class SchedulesModule {}
