import { Module } from '@nestjs/common';
import { APP_FILTER } from '@nestjs/core';
import { AnnouncementsModule } from './announcements/announcements.module';
import { AuthModule } from './auth/auth.module';
import { CatalogModule } from './catalog/catalog.module';
import { ApiExceptionFilter } from './common/api-exception.filter';
import { ConfigModule } from './config/config.module';
import { CourierOrdersModule } from './courier-orders/courier-orders.module';
import { DevicesModule } from './devices/devices.module';
import { HealthModule } from './health/health.module';
import { NotificationsModule } from './notifications/notifications.module';
import { OrdersModule } from './orders/orders.module';
import { UsersModule } from './users/users.module';
import { PrismaModule } from './prisma/prisma.module';
import { RoutesModule } from './routes/routes.module';
import { RunsModule } from './runs/runs.module';
import { SchedulesModule } from './schedules/schedules.module';
import { SettingsModule } from './settings/settings.module';
import { CompletionsModule } from './completions/completions.module';
import { EarningsModule } from './earnings/earnings.module';

@Module({
  imports: [ConfigModule, PrismaModule, AuthModule, HealthModule, UsersModule, CatalogModule, NotificationsModule, DevicesModule, OrdersModule, CourierOrdersModule, SettingsModule, RoutesModule, RunsModule, CompletionsModule, EarningsModule, AnnouncementsModule, SchedulesModule],
  providers: [{ provide: APP_FILTER, useClass: ApiExceptionFilter }],
})
export class AppModule {}
