import { Module } from '@nestjs/common';
import { APP_CONFIG, validateEnv } from './config/env.validation';

@Module({
  providers: [{ provide: APP_CONFIG, useFactory: () => validateEnv(process.env) }],
  exports: [APP_CONFIG],
})
export class AppModule {}
