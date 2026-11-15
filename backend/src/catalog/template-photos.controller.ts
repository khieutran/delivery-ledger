import { Controller, Get, Param, Res, StreamableFile } from '@nestjs/common';
import { Roles } from '../auth/decorators';
import { TemplatesService } from './templates.service';

/** Ảnh mẫu bày trí: quản lý và mọi nhân viên xem được (specs/013 FR-006). */
@Controller('template-photos')
export class TemplatePhotosController {
  constructor(private readonly templates: TemplatesService) {}

  @Roles('ADMIN', 'COURIER')
  @Get(':id')
  async photo(@Param('id') id: string, @Res({ passthrough: true }) response: { setHeader(name: string, value: string): void }) {
    const { bytes, contentType } = await this.templates.photoFile(id.toLowerCase());
    response.setHeader('Content-Type', contentType);
    response.setHeader('Cache-Control', 'private, max-age=604800');
    return new StreamableFile(bytes);
  }
}
