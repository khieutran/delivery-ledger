import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { UUID } from '../common/input';
import { PrismaService } from '../prisma/prisma.service';
import { type PackageInput, type PackageUpdate, toPackageResponse } from './dto/catalog.dto';

const notFound = () => new ApiError(404, 'NOT_FOUND', 'Không tìm thấy gói');
const nameTaken = () => new ApiError(409, 'NAME_TAKEN', 'Tên gói đã có');

@Injectable()
export class PackagesService {
  constructor(private readonly prisma: PrismaService) {}

  async list() {
    const items = await this.prisma.package.findMany({ orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }] });
    return items.map(toPackageResponse);
  }

  async create(input: PackageInput) {
    await this.ensureNameFree(input.name);
    const last = await this.prisma.package.aggregate({ _max: { sortOrder: true } });
    const created = await this.prisma.package.create({
      data: { ...input, sortOrder: (last._max.sortOrder ?? 0) + 1 },
    });
    return toPackageResponse(created);
  }

  async update(id: string, update: PackageUpdate) {
    if (!UUID.test(id) || !(await this.prisma.package.findUnique({ where: { id } }))) throw notFound();
    if (update.name !== undefined) await this.ensureNameFree(update.name, id);
    return toPackageResponse(await this.prisma.package.update({ where: { id }, data: update }));
  }

  /** Tên không phân biệt hoa thường để tránh hai gói gần như trùng. */
  private async ensureNameFree(name: string, exceptId?: string): Promise<void> {
    const existing = await this.prisma.package.findFirst({
      where: { name: { equals: name, mode: 'insensitive' }, ...(exceptId ? { NOT: { id: exceptId } } : {}) },
    });
    if (existing) throw nameTaken();
  }
}
