import { Body, Controller, Get, Put, Query, Req } from "@nestjs/common";
import type { AuthenticatedRequest } from "../auth/auth.guard";
import { Roles } from "../auth/decorators";
import { parseCourierWeek, parseWeekStart } from "./dto/schedule.dto";
import { SchedulesService } from "./schedules.service";

/** Lịch của chính nhân viên (specs/014 US1). */
@Controller("me/schedule")
export class CourierScheduleController {
  constructor(private readonly schedules: SchedulesService) {}

  @Roles("COURIER")
  @Get()
  get(@Req() request: AuthenticatedRequest, @Query("week") week?: string) {
    return this.schedules.courierWeek(
      request.user!.id,
      week === undefined ? undefined : parseWeekStart(week),
    );
  }

  @Roles("COURIER")
  @Put()
  save(@Req() request: AuthenticatedRequest, @Body() body: unknown) {
    return this.schedules.saveCourierWeek(
      request.user!.id,
      parseCourierWeek(body),
    );
  }
}
