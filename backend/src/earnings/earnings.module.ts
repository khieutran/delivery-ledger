import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { CompletionsModule } from '../completions/completions.module';
import { RoutesModule } from '../routes/routes.module';
import { RunsModule } from '../runs/runs.module';
import { WagesService } from './wages.service';

/** Công giao, bảng giá, ca làm, phiếu đối soát (specs/011). */
@Module({
  imports: [AuthModule, CompletionsModule, RoutesModule, RunsModule],
  providers: [WagesService],
  exports: [WagesService],
})
export class EarningsModule {}
