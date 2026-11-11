import { Controller, Get } from '@nestjs/common';
import { Roles } from '../auth/decorators';
import { SettingsService } from './settings.service';

/** Tài khoản nhận chuyển khoản để app nhân viên vẽ VietQR (specs/011 FR-004). */
@Controller('me/payment-account')
export class PaymentAccountController {
  constructor(private readonly settings: SettingsService) {}

  @Roles('COURIER')
  @Get()
  get() {
    return this.settings.paymentAccount();
  }
}
