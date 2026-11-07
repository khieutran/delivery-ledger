import { Body, Controller, Get, HttpCode, Post, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { AllowTemporaryPassword, Authenticated } from '../auth/decorators';
import { parseChangePasswordDto } from './dto/change-password.dto';
import { toUserResponse, type UserResponse } from './dto/user-response.dto';
import { MeService } from './me.service';

@Controller('me')
export class MeController {
  constructor(private readonly me: MeService) {}

  @Authenticated()
  @AllowTemporaryPassword()
  @Get()
  profile(@Req() request: AuthenticatedRequest): UserResponse {
    return toUserResponse(request.user!);
  }

  @Authenticated()
  @AllowTemporaryPassword()
  @HttpCode(204)
  @Post('password')
  changePassword(@Req() request: AuthenticatedRequest, @Body() body: unknown): Promise<void> {
    return this.me.changePassword(request.user!, request.sessionToken!, parseChangePasswordDto(body));
  }
}
