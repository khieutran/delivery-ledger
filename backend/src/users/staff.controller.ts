import { Body, Controller, Get, HttpCode, Param, Patch, Post, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { parseCreateStaffDto, parseUpdateStaffDto } from './dto/staff.dto';
import { StaffService } from './staff.service';

@Controller('staff')
export class StaffController {
  constructor(private readonly staff: StaffService) {}

  @Roles('ADMIN')
  @Get()
  list() {
    return this.staff.list();
  }

  @Roles('ADMIN')
  @Post()
  create(@Body() body: unknown) {
    return this.staff.create(parseCreateStaffDto(body));
  }

  @Roles('ADMIN')
  @Patch(':id')
  update(@Param('id') id: string, @Body() body: unknown) {
    return this.staff.update(id, parseUpdateStaffDto(body));
  }

  @Roles('ADMIN')
  @HttpCode(204)
  @Post(':id/lock')
  lock(@Param('id') id: string, @Req() request: AuthenticatedRequest): Promise<void> {
    return this.staff.lock(id, request.user!.id);
  }

  @Roles('ADMIN')
  @HttpCode(204)
  @Post(':id/unlock')
  unlock(@Param('id') id: string, @Req() request: AuthenticatedRequest): Promise<void> {
    return this.staff.unlock(id, request.user!.id);
  }

  @Roles('ADMIN')
  @HttpCode(200)
  @Post(':id/reset-password')
  resetPassword(@Param('id') id: string, @Req() request: AuthenticatedRequest) {
    return this.staff.resetPassword(id, request.user!.id);
  }
}
