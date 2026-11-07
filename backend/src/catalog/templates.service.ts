import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { UUID } from '../common/input';
import type { CeremonyTemplate, TemplateItem } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { type ItemInput, type TemplateInput, type TemplateUpdate, toItemResponse } from './dto/catalog.dto';

const notFound = () => new ApiError(404, 'NOT_FOUND', 'Không tìm thấy mẫu');
const nameTaken = () => new ApiError(409, 'NAME_TAKEN', 'Tên mẫu đã có');

const withItems = { items: { orderBy: { position: 'asc' as const } } };

function toResponse(template: CeremonyTemplate & { items: TemplateItem[] }) {
  return {
    id: template.id,
    name: template.name,
    isActive: template.isActive,
    items: template.items.map(toItemResponse),
  };
}

function itemRows(items: ItemInput[]) {
  return items.map((item, position) => ({ ...item, position }));
}

@Injectable()
export class TemplatesService {
  constructor(private readonly prisma: PrismaService) {}

  async list() {
    const templates = await this.prisma.ceremonyTemplate.findMany({ include: withItems, orderBy: { name: 'asc' } });
    return templates.map(toResponse);
  }

  async create(input: TemplateInput) {
    await this.ensureNameFree(input.name);
    const created = await this.prisma.ceremonyTemplate.create({
      data: { name: input.name, items: { create: itemRows(input.items) } },
      include: withItems,
    });
    return toResponse(created);
  }

  async update(id: string, update: TemplateUpdate) {
    if (!UUID.test(id) || !(await this.prisma.ceremonyTemplate.findUnique({ where: { id } }))) throw notFound();
    if (update.name !== undefined) await this.ensureNameFree(update.name, id);
    const updated = await this.prisma.$transaction(async (tx) => {
      if (update.items !== undefined) {
        await tx.templateItem.deleteMany({ where: { templateId: id } });
        await tx.templateItem.createMany({ data: itemRows(update.items).map((row) => ({ ...row, templateId: id })) });
      }
      return tx.ceremonyTemplate.update({
        where: { id },
        data: { name: update.name, isActive: update.isActive },
        include: withItems,
      });
    });
    return toResponse(updated);
  }

  private async ensureNameFree(name: string, exceptId?: string): Promise<void> {
    const existing = await this.prisma.ceremonyTemplate.findFirst({
      where: { name: { equals: name, mode: 'insensitive' }, ...(exceptId ? { NOT: { id: exceptId } } : {}) },
    });
    if (existing) throw nameTaken();
  }
}
