import { Body, Controller, Get, Param, Patch, Post } from '@nestjs/common';
import { Roles } from '../auth/decorators';
import { parseTemplateInput, parseTemplateUpdate } from './dto/catalog.dto';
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
}
