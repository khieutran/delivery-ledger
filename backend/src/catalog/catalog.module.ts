import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { PackagesController } from './packages.controller';
import { PackagesService } from './packages.service';
import { TemplatesController } from './templates.controller';
import { TemplatesService } from './templates.service';

@Module({
  imports: [AuthModule],
  controllers: [PackagesController, TemplatesController],
  providers: [PackagesService, TemplatesService],
})
export class CatalogModule {}
