import { Body, Controller, Get, HttpCode, Post, Query, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { parseConfirmInput, parseCourierId, parseDay } from './dto/route.dto';
import { RoutesService } from './routes.service';

/** Tuyến của nhân viên đang đăng nhập. */
@Controller('me/route')
export class CourierRouteController {
  constructor(private readonly routes: RoutesService) {}

  @Roles('COURIER')
  @Get()
  get(@Req() request: AuthenticatedRequest, @Query('day') day: unknown) {
    return this.routes.forCourier(request.user!.id, parseDay(day));
  }

  @Roles('COURIER')
  @HttpCode(200)
  @Post('confirm')
  confirm(@Req() request: AuthenticatedRequest, @Body() body: unknown) {
    const input = parseConfirmInput(body);
    return this.routes.confirm(request.user!.id, input.day, input.orderIds);
  }
}

/** Quản lý xem tuyến của một nhân viên. */
@Controller('routes')
export class RoutesController {
  constructor(private readonly routes: RoutesService) {}

  @Roles('ADMIN')
  @Get()
  get(@Query('courierId') courierId: unknown, @Query('day') day: unknown) {
    return this.routes.forManager(parseCourierId(courierId), parseDay(day));
  }
}
