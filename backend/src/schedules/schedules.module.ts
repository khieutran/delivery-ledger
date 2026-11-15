import { Module } from "@nestjs/common";
import { AuthModule } from "../auth/auth.module";
import { ConfigModule } from "../config/config.module";
import { CourierScheduleController } from "./courier-schedule.controller";
import { ScheduleClock } from "./schedule-clock";
import { SchedulesController } from "./schedules.controller";
import { SchedulesService } from "./schedules.service";

@Module({
  imports: [AuthModule, ConfigModule],
  controllers: [CourierScheduleController, SchedulesController],
  providers: [SchedulesService, ScheduleClock],
  exports: [SchedulesService],
})
export class SchedulesModule {}
