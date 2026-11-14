import { Body, Controller, Delete, Get, HttpCode, Param, Patch, Post, Req } from '@nestjs/common';
import type { Readable } from 'node:stream';
import { Roles } from '../auth/decorators';
import { parseTemplateInput, parseTemplateUpdate } from './dto/catalog.dto';
import { readPhotoBody } from './photo-upload';
import { TemplatesService } from './templates.service';

@Controller('templates')
export class TemplatesController {
  constructor(private readonly templates: TemplatesService) {}

  @Roles('ADMIN')
  @Get()
  list() {
    return this.templates.list();
  }

  @Roles('ADMIN')
  @Post()
  create(@Body() body: unknown) {
    return this.templates.create(parseTemplateInput(body));
  }

  @Roles('ADMIN')
  @Patch(':id')
  update(@Param('id') id: string, @Body() body: unknown) {
    return this.templates.update(id, parseTemplateUpdate(body));
  }

  /** Thân nhị phân JPEG/PNG, không bọc JSON (contracts/api.md). */
  @Roles('ADMIN')
  @Post(':id/photos')
  async addPhoto(@Param('id') id: string, @Req() request: Readable & { headers: Record<string, string | undefined> }) {
    const bytes = await readPhotoBody(request);
    return this.templates.addPhoto(id.toLowerCase(), bytes, request.headers['content-type']);
  }

  @Roles('ADMIN')
  @Delete(':id/photos/:photoId')
  @HttpCode(204)
  async removePhoto(@Param('id') id: string, @Param('photoId') photoId: string) {
    await this.templates.removePhoto(id.toLowerCase(), photoId.toLowerCase());
  }
}
