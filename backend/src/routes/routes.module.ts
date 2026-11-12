import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { CourierRouteController, RoutesController } from './routes.controller';
import { RoutesService } from './routes.service';

@Module({
  imports: [AuthModule],
  controllers: [CourierRouteController, RoutesController],
  providers: [RoutesService],
  exports: [RoutesService],
})
export class RoutesModule {}
