import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { NotificationsModule } from '../notifications/notifications.module';
import { AnnouncementsController, CourierAnnouncementsController } from './announcements.controller';
import { AnnouncementsService } from './announcements.service';

@Module({
  imports: [AuthModule, NotificationsModule],
  controllers: [AnnouncementsController, CourierAnnouncementsController],
  providers: [AnnouncementsService],
})
export class AnnouncementsModule {}
