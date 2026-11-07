import { Controller, Get, Param, Query } from '@nestjs/common';
import { Roles } from '../auth/decorators';
import { parseOrderQuery } from './dto/order-query.dto';
import { OrdersService } from './orders.service';

@Controller('orders')
export class OrdersController {
  constructor(private readonly orders: OrdersService) {}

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
