import { Controller, Get, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from '../auth/auth.guard';
import { AllowTemporaryPassword, Authenticated } from '../auth/decorators';
import { toUserResponse, type UserResponse } from './dto/user-response.dto';

@Controller('me')
export class MeController {
  @Authenticated()
  @AllowTemporaryPassword()
  @Get()
  profile(@Req() request: AuthenticatedRequest): UserResponse {
    return toUserResponse(request.user!);
  }
}
