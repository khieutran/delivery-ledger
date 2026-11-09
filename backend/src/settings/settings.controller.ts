import { Body, Controller, Get, Put, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { parseSettingsInput } from './dto/settings.dto';
import { SettingsService } from './settings.service';

/** Tên, địa chỉ công ty và ngưỡng cảnh báo sát giờ. */
@Controller('settings')
export class SettingsController {
  constructor(private readonly settings: SettingsService) {}

  @Roles('ADMIN')
  @Get()
  get() {
    return this.settings.get();
  }

  @Roles('ADMIN')
  @Put()
  update(@Req() request: AuthenticatedRequest, @Body() body: unknown) {
    return this.settings.update(parseSettingsInput(body), request.user!.id);
  }
}
