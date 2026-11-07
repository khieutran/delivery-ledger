import { Module } from "@nestjs/common";
import { AuthModule } from "../auth/auth.module";
import { OrderImportService } from "./order-import.service";
import { OrdersController } from "./orders.controller";
import { OrdersService } from "./orders.service";

@Module({
  imports: [AuthModule],
  controllers: [OrdersController],
  providers: [OrdersService, OrderImportService],
})
export class OrdersModule {}
