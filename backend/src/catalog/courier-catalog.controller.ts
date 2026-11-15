import { Controller, Get, Param } from '@nestjs/common';
import { Roles } from '../auth/decorators';
import { PrismaService } from '../prisma/prisma.service';
import { toItemResponse } from './dto/catalog.dto';
import { TemplatesService } from './templates.service';

/** Tra cứu của nhân viên: chỉ đọc (specs/013 US2, US4, US5). */
@Controller('me')
export class CourierCatalogController {
  constructor(
    private readonly templates: TemplatesService,
    private readonly prisma: PrismaService,
  ) {}

  /** Gói đang bán theo thứ tự, mẫu đang dùng theo tên, thông tin công ty. */
  @Roles('COURIER')
  @Get('catalog')
  async catalog() {
    const [packages, templates, company] = await Promise.all([
      this.prisma.package.findMany({
        where: { isActive: true },
        orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
        include: { items: { orderBy: { position: 'asc' } } },
      }),
      this.prisma.ceremonyTemplate.findMany({
        where: { isActive: true },
        orderBy: { name: 'asc' },
        include: { photos: { orderBy: { position: 'asc' }, select: { id: true } } },
      }),
      this.prisma.companySettings.findUnique({ where: { id: 1 } }),
    ]);
    return {
      packages: packages.map((pkg) => ({
        id: pkg.id,
        name: pkg.name,
        priceVnd: pkg.priceVnd,
        items: pkg.items.map(toItemResponse),
      })),
      templates: templates.map((template) => ({
        id: template.id,
        name: template.name,
        steps: template.steps ?? [],
        photoIds: template.photos.map((photo) => photo.id),
      })),
      company: { name: company?.name ?? '', address: company?.address ?? '', phone: company?.phone ?? '' },
    };
  }

  @Roles('COURIER')
  @Get('templates/:id')
  template(@Param('id') id: string) {
    return this.templates.forCourier(id.toLowerCase());
  }
}
