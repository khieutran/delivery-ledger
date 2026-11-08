import { Module } from '@nestjs/common';
import { ConfigModule } from '../config/config.module';
import { APP_CONFIG, type AppConfig } from '../config/env.validation';
import { FakeSender } from './fake.sender';
import { FcmSender } from './fcm.sender';
import { NotificationsService } from './notifications.service';
import { PUSH_SENDER } from './push-sender';

@Module({
  imports: [ConfigModule],
  providers: [
    {
      provide: PUSH_SENDER,
      inject: [APP_CONFIG],
      useFactory: (config: AppConfig) =>
        config.push.driver === 'fcm' ? FcmSender.fromCredentialsFile(config.push.credentialsFile) : new FakeSender(),
    },
    NotificationsService,
  ],
  exports: [NotificationsService],
})
export class NotificationsModule {}
