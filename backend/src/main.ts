import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { AppModule } from './app.module';
import { APP_CONFIG, type AppConfig } from './config/env.validation';

async function bootstrap(): Promise<void> {
  const app = await NestFactory.create<NestExpressApplication>(AppModule);
  // Một lượt nhập 500 đơn lớn hơn giới hạn mặc định 100 KB; ảnh tới nơi tối đa 1,5 MB
  // gửi dạng base64 nên cần khoảng 2,1 MB.
  app.useBodyParser('json', { limit: '3mb' });
  const config = app.get<AppConfig>(APP_CONFIG);
  app.enableCors({
    origin: (origin: string | undefined, callback: (error: Error | null, allow?: boolean) => void) => {
      callback(null, !origin || config.corsOrigins.includes(origin));
    },
    methods: ['GET', 'POST', 'PATCH', 'PUT', 'DELETE'],
    allowedHeaders: ['authorization', 'content-type'],
  });
  app.enableShutdownHooks();
  await app.listen(config.port);
}

void bootstrap();
