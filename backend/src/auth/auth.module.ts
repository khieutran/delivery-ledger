import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { PrismaModule } from '../prisma/prisma.module';
import { SecurityLogService } from '../security-log/security-log.service';
import { AuthGuard } from './auth.guard';
import { SessionService } from './session.service';

@Module({
  imports: [PrismaModule],
  providers: [SessionService, SecurityLogService, { provide: APP_GUARD, useClass: AuthGuard }],
  exports: [SessionService, SecurityLogService],
})
export class AuthModule {}
