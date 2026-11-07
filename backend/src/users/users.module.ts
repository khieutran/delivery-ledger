import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { SecurityLogModule } from '../security-log/security-log.module';
import { MeController } from './me.controller';
import { MeService } from './me.service';
import { StaffController } from './staff.controller';
import { StaffService } from './staff.service';

@Module({
  imports: [AuthModule, SecurityLogModule],
  controllers: [MeController, StaffController],
  providers: [MeService, StaffService],
})
export class UsersModule {}
