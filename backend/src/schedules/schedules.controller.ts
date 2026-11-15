import {
  Body,
  Controller,
  Get,
  HttpCode,
  Param,
  Post,
  Put,
  Query,
  Req,
} from "@nestjs/common";
import type { AuthenticatedRequest } from "../auth/auth.guard";
import { Roles } from "../auth/decorators";
import { ApiError } from "../common/api-error";
import { asObject, UUID } from "../common/input";
import { parseDate, parseDay, parseWeekStart } from "./dto/schedule.dto";
import { SchedulesService } from "./schedules.service";

const notFound = () =>
  new ApiError(404, "NOT_FOUND", "Không tìm thấy nhân viên giao hàng");

/** Quản lý xem và sửa lịch của mọi nhân viên (specs/014 US2). */
@Controller("schedules")
export class SchedulesController {
  constructor(private readonly schedules: SchedulesService) {}

  @Roles("ADMIN")
  @Get()
  list(@Query("week") week: string) {
    return this.schedules.managerWeek(parseWeekStart(week));
  }

  @Roles("ADMIN")
  @Put(":userId/days/:date")
  async saveDay(
    @Req() request: AuthenticatedRequest,
    @Param("userId") userId: string,
    @Param("date") date: string,
    @Body() body: unknown,
  ) {
    if (!UUID.test(userId)) throw notFound();
    const result = await this.schedules.saveDayByManager(
      userId.toLowerCase(),
      parseDay(body, parseDate(date)),
      request.user!.id,
    );
    return result.week;
  }

  @Roles("ADMIN")
  @Post(":userId/fill")
  @HttpCode(200)
  async fill(
    @Req() request: AuthenticatedRequest,
    @Param("userId") userId: string,
    @Body() body: unknown,
  ) {
    if (!UUID.test(userId)) throw notFound();
    const weekStart = parseWeekStart(asObject(body).weekStart);
    return (
      await this.schedules.fillWeek(
        userId.toLowerCase(),
        weekStart,
        request.user!.id,
      )
    ).week;
  }
}
