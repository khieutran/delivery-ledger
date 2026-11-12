import { Body, Controller, Get, Post, Req, Res } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { Roles } from '../auth/decorators';
import { asObject, invalidInput, UUID } from '../common/input';
import { ShiftsService } from './shifts.service';

/** Ca làm của nhân viên đang đăng nhập (specs/011 US3). */
@Controller('me')
export class ShiftsController {
  constructor(private readonly shifts: ShiftsService) {}

  @Roles('COURIER')
  @Get('shift')
  current(@Req() request: AuthenticatedRequest) {
    return this.shifts.current(request.user!.id);
  }

  @Roles('COURIER')
  @Get('shifts')
  history(@Req() request: AuthenticatedRequest) {
    return this.shifts.history(request.user!.id);
  }

  @Roles('COURIER')
  @Post('shifts')
  async close(
    @Req() request: AuthenticatedRequest,
    @Body() body: unknown,
    @Res({ passthrough: true }) response: { status(code: number): unknown },
  ) {
    const id = asObject(body).id;
    if (typeof id !== 'string' || !UUID.test(id)) throw invalidInput('Mã ca không hợp lệ');
    const { created, shift } = await this.shifts.close(request.user!.id, id.toLowerCase());
    response.status(created ? 201 : 200);
    return shift;
  }
}
