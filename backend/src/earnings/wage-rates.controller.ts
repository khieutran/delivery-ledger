import { Body, Controller, Get, Post, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { parseWageRateInput } from './dto/wage-rate.dto';
import { WageRatesService } from './wage-rates.service';

/** Bảng giá công giao trong Cài đặt của quản lý (specs/011 US5). */
@Controller('wage-rates')
export class WageRatesController {
  constructor(private readonly rates: WageRatesService) {}

  @Roles('ADMIN')
  @Get()
  list() {
    return this.rates.list();
  }

  @Roles('ADMIN')
  @Post()
  create(@Req() request: AuthenticatedRequest, @Body() body: unknown) {
    return this.rates.create(parseWageRateInput(body), request.user!.id);
  }
}
