import { Body, Controller, Get, HttpCode, Param, Patch, Post, Query, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { AssignmentService } from './assignment.service';
import {
  parseAssigneeDates,
  parseAssigneeOrderIds,
  parseAssignInput,
  parseUnassignInput,
} from './dto/assign-input.dto';
import { parseDuplicateCheck, parseImportInput, parseOrderInput } from './dto/order-input.dto';
import { parseOrderQuery } from './dto/order-query.dto';
import { OrderImportService } from './order-import.service';
import { OrdersService } from './orders.service';

@Controller('orders')
export class OrdersController {
  constructor(
    private readonly orders: OrdersService,
    private readonly imports: OrderImportService,
    private readonly assignment: AssignmentService,
  ) {}

  @Roles('ADMIN')
  @Get('assignees')
  assignees(@Query() query: Record<string, unknown>) {
    return this.assignment.assignees(parseAssigneeDates(query), parseAssigneeOrderIds(query));
  }

  @Roles('ADMIN')
  @HttpCode(200)
  @Post('assign')
  assign(@Body() body: unknown, @Req() request: AuthenticatedRequest) {
    const input = parseAssignInput(body);
    return this.assignment.assign(input.orderIds, input.assigneeId, request.user!.id);
  }

  @Roles('ADMIN')
  @HttpCode(200)
  @Post('unassign')
  unassign(@Body() body: unknown, @Req() request: AuthenticatedRequest) {
    return this.assignment.unassign(parseUnassignInput(body).orderIds, request.user!.id);
  }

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

  @Roles('ADMIN')
  @Post()
  create(@Body() body: unknown, @Req() request: AuthenticatedRequest) {
    return this.orders.create(parseOrderInput(body), request.user!.id);
  }

  @Roles('ADMIN')
  @Patch(':id')
  update(@Param('id') id: string, @Body() body: unknown, @Req() request: AuthenticatedRequest) {
    return this.orders.update(id, body, request.user!.id);
  }

  @Roles('ADMIN')
  @HttpCode(200)
  @Post(':id/cancel')
  cancel(@Param('id') id: string, @Req() request: AuthenticatedRequest) {
    return this.orders.cancel(id, request.user!.id);
  }
}
