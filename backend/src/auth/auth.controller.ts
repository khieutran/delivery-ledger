import { Body, Controller, HttpCode, Post, Req } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import type { client_app } from '../generated/prisma/client';
import type { AuthenticatedRequest } from './auth.guard';
import { AuthService } from './auth.service';
import { AllowTemporaryPassword, Authenticated, Public } from './decorators';

interface LoginBody {
  phone: string;
  password: string;
  app: client_app;
}

function parseLoginBody(body: unknown): LoginBody {
  const { phone, password, app } = (body ?? {}) as Record<string, unknown>;
  const validApp = app === 'ADMIN_WEB' || app === 'COURIER_APP';
  if (typeof phone !== 'string' || !phone || typeof password !== 'string' || !password || !validApp) {
    throw new ApiError(400, 'VALIDATION_ERROR', 'Dữ liệu đăng nhập không hợp lệ');
  }
  return { phone, password, app };
}

@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Public()
  @HttpCode(200)
  @Post('login')
  login(@Body() body: unknown) {
    const { phone, password, app } = parseLoginBody(body);
    return this.auth.login(phone, password, app);
  }

  @Authenticated()
  @AllowTemporaryPassword()
  @HttpCode(204)
  @Post('logout')
  logout(@Req() request: AuthenticatedRequest): Promise<void> {
    return this.auth.logout(request.sessionToken!);
  }
}
