import { Controller, Get, Header, Param, Req, StreamableFile } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { ApiError } from '../common/api-error';
import { UUID } from '../common/input';
import { CompletionsService } from './completions.service';

/** Ảnh báo cáo và ảnh chuyển khoản: quản lý và nhân viên đang giữ đơn xem được (FR-016). */
@Controller('completion-photos')
export class CompletionPhotosController {
  constructor(private readonly completions: CompletionsService) {}

  @Roles('ADMIN', 'COURIER')
  @Get(':id')
  @Header('Content-Type', 'image/jpeg')
  @Header('Cache-Control', 'private, max-age=86400')
  async photo(@Req() request: AuthenticatedRequest, @Param('id') id: string) {
    if (!UUID.test(id)) throw new ApiError(404, 'PHOTO_NOT_FOUND', 'Không có ảnh này');
    return new StreamableFile(await this.completions.photoFile(request.user!, id.toLowerCase()));
  }
}
