import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { ConfigModule } from '../config/config.module';
import { PhotoStore } from '../runs/photo-store';
import { CourierCatalogController } from './courier-catalog.controller';
import { PackagesController } from './packages.controller';
import { PackagesService } from './packages.service';
import { TemplatePhotosController } from './template-photos.controller';
import { TemplatesController } from './templates.controller';
import { TemplatesService } from './templates.service';

@Module({
  imports: [AuthModule, ConfigModule],
  controllers: [PackagesController, TemplatesController, TemplatePhotosController, CourierCatalogController],
  providers: [PackagesService, TemplatesService, PhotoStore],
})
export class CatalogModule {}
