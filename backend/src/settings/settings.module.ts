import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { PaymentAccountController } from './payment-account.controller';
import { SettingsController } from './settings.controller';
import { SettingsService } from './settings.service';

@Module({
  imports: [AuthModule],
  controllers: [SettingsController, PaymentAccountController],
  providers: [SettingsService],
})
export class SettingsModule {}
