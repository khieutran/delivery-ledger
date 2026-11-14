import { Controller, Get, Param } from '@nestjs/common';
import { Roles } from '../auth/decorators';
import { TemplatesService } from './templates.service';

/** Tra cứu của nhân viên: chỉ đọc (specs/013 US2, US4). */
@Controller('me')
export class CourierCatalogController {
  constructor(private readonly templates: TemplatesService) {}

  @Roles('COURIER')
  @Get('templates/:id')
  template(@Param('id') id: string) {
    return this.templates.forCourier(id.toLowerCase());
  }
}
