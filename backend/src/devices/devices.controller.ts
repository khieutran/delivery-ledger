import { Body, Controller, Delete, HttpCode, Param, Post, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { DevicesService } from './devices.service';
import { parseRegisterDevice } from './dto/register-device.dto';

/** Máy nhận thông báo đẩy của nhân viên. */
@Controller('me/devices')
export class DevicesController {
  constructor(private readonly devices: DevicesService) {}

  @Roles('COURIER')
  @HttpCode(204)
  @Post()
  register(@Req() request: AuthenticatedRequest, @Body() body: unknown): Promise<void> {
    return this.devices.register(request.user!.id, request.sessionToken!, parseRegisterDevice(body));
  }

  @Roles('COURIER')
  @HttpCode(204)
  @Delete(':token')
  remove(@Req() request: AuthenticatedRequest, @Param('token') token: string): Promise<void> {
    return this.devices.remove(request.user!.id, token);
  }
}
