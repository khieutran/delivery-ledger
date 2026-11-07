import { Body, Controller, Get, HttpCode, Param, Post, Query, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { parseDuplicateCheck, parseImportInput } from './dto/order-input.dto';
import { parseOrderQuery } from './dto/order-query.dto';
import { OrderImportService } from './order-import.service';
import { OrdersService } from './orders.service';

@Controller('orders')
export class OrdersController {
  constructor(
    private readonly orders: OrdersService,
    private readonly imports: OrderImportService,
  ) {}

  @Roles('ADMIN')
  @HttpCode(200)
  @Post('import/check')
  checkImport(@Body() body: unknown) {
    return this.imports.check(parseDuplicateCheck(body));
  }

  @Roles('ADMIN')
  @Post('import')
  saveImport(@Body() body: unknown, @Req() request: AuthenticatedRequest) {
    return this.imports.save(parseImportInput(body), request.user!.id);
  }

  @Roles('ADMIN')
  @Get()
  list(@Query() query: Record<string, unknown>) {
    return this.orders.list(parseOrderQuery(query));
  }

  @Roles('ADMIN')
  @Get(':id')
  get(@Param('id') id: string) {
    return this.orders.get(id);
  }
}
