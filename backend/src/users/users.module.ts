import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { SecurityLogModule } from '../security-log/security-log.module';
import { MeController } from './me.controller';
import { MeService } from './me.service';

@Module({
  imports: [AuthModule, SecurityLogModule],
  controllers: [MeController],
  providers: [MeService],
})
export class UsersModule {}
