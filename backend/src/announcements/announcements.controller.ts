import { Body, Controller, Delete, Get, HttpCode, Param, Patch, Post, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { AnnouncementsService } from './announcements.service';
import { parseAnnouncementInput, parseAnnouncementUpdate } from './dto/announcement.dto';

/** Quản lý đăng, sửa, gỡ thông báo công ty. */
@Controller('announcements')
export class AnnouncementsController {
  constructor(private readonly announcements: AnnouncementsService) {}

  @Roles('ADMIN')
  @Get()
  list() {
    return this.announcements.list();
  }

  @Roles('ADMIN')
  @Post()
  create(@Req() request: AuthenticatedRequest, @Body() body: unknown) {
    return this.announcements.create(request.user!.id, parseAnnouncementInput(body));
  }

  @Roles('ADMIN')
  @Patch(':id')
  update(@Param('id') id: string, @Body() body: unknown) {
    return this.announcements.update(id, parseAnnouncementUpdate(body));
  }

  @Roles('ADMIN')
  @Delete(':id')
  @HttpCode(204)
  async remove(@Param('id') id: string) {
    await this.announcements.remove(id);
  }
}

/** Nhân viên đọc thông báo và đánh dấu đã đọc. */
@Controller('me/announcements')
export class CourierAnnouncementsController {
  constructor(private readonly announcements: AnnouncementsService) {}

  @Roles('COURIER')
  @Get()
  list(@Req() request: AuthenticatedRequest) {
    return this.announcements.forCourier(request.user!.id);
  }

  @Roles('COURIER')
  @Post(':id/read')
  @HttpCode(204)
  async read(@Req() request: AuthenticatedRequest, @Param('id') id: string) {
    await this.announcements.markRead(request.user!.id, id);
  }
}
