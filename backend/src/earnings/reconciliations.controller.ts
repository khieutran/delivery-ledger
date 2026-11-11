import { Body, Controller, Get, HttpCode, Param, Post, Req, Res } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { asObject } from '../common/input';
import { parseOrderIds, parseReconciliationInput } from './dto/reconciliation.dto';
import { ReconciliationsService } from './reconciliations.service';

/** Phiếu đối soát của quản lý (specs/011 US4). */
@Controller('reconciliations')
export class ReconciliationsController {
  constructor(private readonly reconciliations: ReconciliationsService) {}

  @Roles('ADMIN')
  @Post('preview')
  @HttpCode(200)
  preview(@Body() body: unknown) {
    return this.reconciliations.preview(parseOrderIds(asObject(body).orderIds));
  }

  @Roles('ADMIN')
  @Post()
  async create(
    @Req() request: AuthenticatedRequest,
    @Body() body: unknown,
    @Res({ passthrough: true }) response: { status(code: number): unknown },
  ) {
    const { created, ticket } = await this.reconciliations.create(parseReconciliationInput(body), request.user!.id);
    response.status(created ? 201 : 200);
    return ticket;
  }

  @Roles('ADMIN')
  @Get()
  list() {
    return this.reconciliations.list();
  }

  @Roles('ADMIN')
  @Get(':id')
  get(@Param('id') id: string) {
    return this.reconciliations.get(id);
  }
}
