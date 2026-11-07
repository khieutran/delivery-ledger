import { Body, Controller, Get, Param, Patch, Post } from '@nestjs/common';
import { Roles } from '../auth/decorators';
import { parsePackageInput, parsePackageUpdate } from './dto/catalog.dto';
import { PackagesService } from './packages.service';

@Controller('packages')
export class PackagesController {
  constructor(private readonly packages: PackagesService) {}

  @Roles('ADMIN')
  @Get()
  list() {
    return this.packages.list();
  }

  @Roles('ADMIN')
  @Post()
  create(@Body() body: unknown) {
    return this.packages.create(parsePackageInput(body));
  }

  @Roles('ADMIN')
  @Patch(':id')
  update(@Param('id') id: string, @Body() body: unknown) {
    return this.packages.update(id, parsePackageUpdate(body));
  }
}
