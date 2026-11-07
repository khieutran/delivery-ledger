import { Body, Controller, HttpCode, Post, Req } from '@nestjs/common';
import type { AuthenticatedRequest } from './auth.guard';
import { AuthService } from './auth.service';
import { AllowTemporaryPassword, Authenticated, Public } from './decorators';
import { parseLoginDto } from './dto/login.dto';

@Controller('auth')
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Public()
  @HttpCode(200)
  @Post('login')
  login(@Body() body: unknown) {
    const { phone, password, app } = parseLoginDto(body);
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
