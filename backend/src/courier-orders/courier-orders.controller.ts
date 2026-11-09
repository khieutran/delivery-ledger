import { Body, Controller, Get, HttpCode, Param, Post, Query, Req, Res } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { CourierOrdersService } from './courier-orders.service';
import { parseContactInput, parseCourierRange, parseRejectInput } from './dto/courier-query.dto';

/** Đơn được chia cho nhân viên đang đăng nhập. */
@Controller('me/orders')
export class CourierOrdersController {
  constructor(private readonly orders: CourierOrdersService) {}

  @Roles('COURIER')
  @Get()
  list(@Req() request: AuthenticatedRequest, @Query() query: Record<string, unknown>) {
    return this.orders.list(request.user!.id, parseCourierRange(query));
  }

  @Roles('COURIER')
  @Get(':id')
  get(@Req() request: AuthenticatedRequest, @Param('id') id: string) {
    return this.orders.get(request.user!.id, id);
  }

  @Roles('COURIER')
  @HttpCode(200)
  @Post(':id/reject')
  reject(@Req() request: AuthenticatedRequest, @Param('id') id: string, @Body() body: unknown) {
    return this.orders.reject(request.user!.id, id, parseRejectInput(body).reason);
  }

  @Roles('COURIER')
  @Post(':id/contacts')
  async addContact(
    @Req() request: AuthenticatedRequest,
    @Param('id') id: string,
    @Body() body: unknown,
    @Res({ passthrough: true }) response: { status(code: number): unknown },
  ) {
    const { created, contact } = await this.orders.addContact(request.user!.id, id, parseContactInput(body));
    response.status(created ? 201 : 200);
    return contact;
  }
}
