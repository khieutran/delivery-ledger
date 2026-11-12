import { Body, Controller, HttpCode, Param, Post, Req, Res } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { UUID } from '../common/input';
import { ApiError } from '../common/api-error';
import { CourierOrdersService } from '../courier-orders/courier-orders.service';
import { CompletionsService } from './completions.service';
import { parseCompleteInput, parsePhotoInput } from './dto/completion.dto';

const orderNotFound = () => new ApiError(404, 'ORDER_NOT_FOUND', 'Đơn không còn được giao cho bạn');

/** Nhân viên gửi ảnh báo cáo và hoàn thành đơn (specs/011 R1). */
@Controller('me/orders/:id')
export class CourierCompletionsController {
  constructor(
    private readonly completions: CompletionsService,
    private readonly orders: CourierOrdersService,
  ) {}

  @Roles('COURIER')
  @Post('photos')
  async photo(
    @Req() request: AuthenticatedRequest,
    @Param('id') id: string,
    @Body() body: unknown,
    @Res({ passthrough: true }) response: { status(code: number): unknown },
  ) {
    if (!UUID.test(id)) throw orderNotFound();
    const { created, photo } = await this.completions.uploadPhoto(request.user!.id, id.toLowerCase(), parsePhotoInput(body));
    response.status(created ? 201 : 200);
    return photo;
  }

  @Roles('COURIER')
  @HttpCode(200)
  @Post('complete')
  async complete(@Req() request: AuthenticatedRequest, @Param('id') id: string, @Body() body: unknown) {
    if (!UUID.test(id)) throw orderNotFound();
    await this.completions.complete(request.user!.id, id.toLowerCase(), parseCompleteInput(body));
    return this.orders.get(request.user!.id, id);
  }
}
