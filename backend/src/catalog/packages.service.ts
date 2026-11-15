import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { UUID } from '../common/input';
import { PrismaService } from '../prisma/prisma.service';
import { type ItemInput, type PackageInput, type PackageUpdate, toPackageResponse } from './dto/catalog.dto';

const withItems = { items: { orderBy: { position: 'asc' as const } } };

function itemRows(items: ItemInput[]) {
  return items.map((item, position) => ({ ...item, position }));
}

const notFound = () => new ApiError(404, 'NOT_FOUND', 'Không tìm thấy gói');
const nameTaken = () => new ApiError(409, 'NAME_TAKEN', 'Tên gói đã có');

@Injectable()
export class PackagesService {
  constructor(private readonly prisma: PrismaService) {}

  async list() {
    const items = await this.prisma.package.findMany({
      include: withItems,
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
    });
    return items.map(toPackageResponse);
  }

  async create(input: PackageInput) {
    await this.ensureNameFree(input.name);
    const last = await this.prisma.package.aggregate({ _max: { sortOrder: true } });
    const created = await this.prisma.package.create({
      data: {
        name: input.name,
        priceVnd: input.priceVnd,
        sortOrder: (last._max.sortOrder ?? 0) + 1,
        items: { create: itemRows(input.items) },
      },
      include: withItems,
    });
    return toPackageResponse(created);
  }

  async update(id: string, update: PackageUpdate) {
    if (!UUID.test(id) || !(await this.prisma.package.findUnique({ where: { id } }))) throw notFound();
    if (update.name !== undefined) await this.ensureNameFree(update.name, id);
    const { items, ...fields } = update;
    const updated = await this.prisma.$transaction(async (tx) => {
      if (items !== undefined) {
        await tx.packageItem.deleteMany({ where: { packageId: id } });
        await tx.packageItem.createMany({ data: itemRows(items).map((row) => ({ ...row, packageId: id })) });
      }
      return tx.package.update({ where: { id }, data: fields, include: withItems });
    });
    return toPackageResponse(updated);
  }

  /** Tên không phân biệt hoa thường để tránh hai gói gần như trùng. */
  private async ensureNameFree(name: string, exceptId?: string): Promise<void> {
    const existing = await this.prisma.package.findFirst({
      where: { name: { equals: name, mode: 'insensitive' }, ...(exceptId ? { NOT: { id: exceptId } } : {}) },
    });
    if (existing) throw nameTaken();
  }
}
