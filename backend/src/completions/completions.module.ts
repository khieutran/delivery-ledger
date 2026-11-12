import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { CourierOrdersModule } from '../courier-orders/courier-orders.module';
import { RunsModule } from '../runs/runs.module';
import { CompletionPhotosController } from './completion-photos.controller';
import { CompletionsService } from './completions.service';
import { CourierCompletionsController } from './courier-completions.controller';

@Module({
  imports: [AuthModule, RunsModule, CourierOrdersModule],
  controllers: [CourierCompletionsController, CompletionPhotosController],
  providers: [CompletionsService],
  exports: [CompletionsService],
})
export class CompletionsModule {}
