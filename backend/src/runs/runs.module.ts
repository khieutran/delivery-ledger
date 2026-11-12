import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { ConfigModule } from '../config/config.module';
import { CourierRunsController } from './courier-runs.controller';
import { PhotoStore } from './photo-store';
import { RetentionService } from './retention.service';
import { RunsController } from './runs.controller';
import { RunsService } from './runs.service';

@Module({
  imports: [AuthModule, ConfigModule],
  controllers: [CourierRunsController, RunsController],
  providers: [RunsService, PhotoStore, RetentionService],
  exports: [RunsService, PhotoStore],
})
export class RunsModule {}
