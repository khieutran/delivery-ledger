import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { CompletionsModule } from '../completions/completions.module';
import { RoutesModule } from '../routes/routes.module';
import { RunsModule } from '../runs/runs.module';
import { IncomeController } from './income.controller';
import { IncomeService } from './income.service';
import { ReconciliationsController } from './reconciliations.controller';
import { ReconciliationsService } from './reconciliations.service';
import { ShiftsAdminController } from './shifts-admin.controller';
import { ShiftsController } from './shifts.controller';
import { ShiftsService } from './shifts.service';
import { WageRatesController } from './wage-rates.controller';
import { WageRatesService } from './wage-rates.service';
import { WagesService } from './wages.service';

/** Công giao, bảng giá, ca làm, phiếu đối soát (specs/011). */
@Module({
  imports: [AuthModule, CompletionsModule, RoutesModule, RunsModule],
  controllers: [ShiftsController, IncomeController, ShiftsAdminController, ReconciliationsController, WageRatesController],
  providers: [WagesService, ShiftsService, IncomeService, ReconciliationsService, WageRatesService],
  exports: [WagesService],
})
export class EarningsModule {}
