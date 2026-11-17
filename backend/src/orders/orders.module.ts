import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { NotificationsModule } from '../notifications/notifications.module';
import { RunsModule } from '../runs/runs.module';
import { SchedulesModule } from '../schedules/schedules.module';
import { AssignmentService } from './assignment.service';
import { OrderImportService } from './order-import.service';
import { OrdersController } from './orders.controller';
import { OrdersService } from './orders.service';

@Module({
  imports: [AuthModule, NotificationsModule, RunsModule, SchedulesModule],
  controllers: [OrdersController],
  providers: [OrdersService, OrderImportService, AssignmentService],
})
export class OrdersModule {}
