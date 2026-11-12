import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { CourierOrdersController } from './courier-orders.controller';
import { CourierOrdersService } from './courier-orders.service';

@Module({
  imports: [AuthModule],
  controllers: [CourierOrdersController],
  providers: [CourierOrdersService],
  exports: [CourierOrdersService],
})
export class CourierOrdersModule {}
