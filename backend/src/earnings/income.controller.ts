import { Controller, Get, Query, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { parseIncomeDay, parseIncomeMonth } from './dto/income.dto';
import { IncomeService } from './income.service';

/** Thu nhập của nhân viên đang đăng nhập (specs/012 US1, US2). */
@Controller('me/income')
export class IncomeController {
  constructor(private readonly income: IncomeService) {}

  @Roles('COURIER')
  @Get('day')
  day(@Req() request: AuthenticatedRequest, @Query('day') day: unknown) {
    return this.income.day(request.user!.id, parseIncomeDay(day));
  }

  @Roles('COURIER')
  @Get('month')
  month(@Req() request: AuthenticatedRequest, @Query('month') month: unknown) {
    return this.income.month(request.user!.id, parseIncomeMonth(month));
  }
}
