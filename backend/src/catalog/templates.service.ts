import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { UUID } from '../common/input';
import type { CeremonyTemplate, TemplatePhoto } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { PhotoStore } from '../runs/photo-store';
import { type TemplateInput, type TemplateUpdate } from './dto/catalog.dto';
import { detectPhoto } from './photo-upload';

const notFound = () => new ApiError(404, 'NOT_FOUND', 'Không tìm thấy mẫu');
const nameTaken = () => new ApiError(409, 'NAME_TAKEN', 'Tên mẫu đã có');
const photoNotFound = () => new ApiError(404, 'PHOTO_NOT_FOUND', 'Không có ảnh này');
const photoLimit = () => new ApiError(409, 'PHOTO_LIMIT', `Mỗi mẫu tối đa ${MAX_PHOTOS} ảnh`);
const badPhotoOrder = () => new ApiError(400, 'VALIDATION_ERROR', 'Thứ tự ảnh phải gồm đúng các ảnh của mẫu');

/** Tối đa 6 ảnh mỗi mẫu (specs/013 FR-006). */
const MAX_PHOTOS = 6;

type TemplateWithPhotos = CeremonyTemplate & { photos: TemplatePhoto[] };

const withPhotos = { photos: { orderBy: { position: 'asc' as const } } };

function photoResponse(photo: TemplatePhoto) {
  return { id: photo.id, contentType: photo.contentType, sizeBytes: photo.sizeBytes };
}

function toResponse(template: TemplateWithPhotos) {
  return {
    id: template.id,
    name: template.name,
    isActive: template.isActive,
    steps: template.steps ?? [],
    photos: template.photos.map(photoResponse),
  };
}

/** Bản cho nhân viên: chỉ id ảnh, tải ảnh qua `GET /template-photos/:id`. */
export function toCourierTemplate(template: TemplateWithPhotos) {
  return {
    id: template.id,
    name: template.name,
    steps: template.steps ?? [],
    photoIds: template.photos.map((photo) => photo.id),
    isActive: template.isActive,
  };
}

@Injectable()
export class TemplatesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly photos: PhotoStore,
  ) {}

  async list() {
    const templates = await this.prisma.ceremonyTemplate.findMany({ orderBy: { name: 'asc' }, include: withPhotos });
    return templates.map(toResponse);
  }

  async create(input: TemplateInput) {
    await this.ensureNameFree(input.name);
    const created = await this.prisma.ceremonyTemplate.create({
      data: { name: input.name, steps: input.steps },
      include: withPhotos,
    });
    return toResponse(created);
  }

  async update(id: string, update: TemplateUpdate) {
    const current = await this.find(id);
    if (update.name !== undefined) await this.ensureNameFree(update.name, id);
    if (update.photoOrder !== undefined) {
      const existing = new Set(current.photos.map((photo) => photo.id));
      const wanted = new Set(update.photoOrder);
      const same =
        update.photoOrder.length === existing.size &&
        wanted.size === existing.size &&
        update.photoOrder.every((photoId) => existing.has(photoId));
      if (!same) throw badPhotoOrder();
    }
    const updated = await this.prisma.$transaction(async (tx) => {
      if (update.photoOrder) {
        for (const [position, photoId] of update.photoOrder.entries()) {
          await tx.templatePhoto.update({ where: { id: photoId }, data: { position } });
        }
      }
      return tx.ceremonyTemplate.update({
        where: { id },
        data: { name: update.name, isActive: update.isActive, steps: update.steps },
        include: withPhotos,
      });
    });
    return toResponse(updated);
  }

  async addPhoto(id: string, bytes: Buffer, declaredType: string | undefined) {
    const template = await this.find(id);
    const kind = detectPhoto(bytes, declaredType);
    if (template.photos.length >= MAX_PHOTOS) throw photoLimit();
    const fileName = await this.photos.save(bytes, kind.extension);
    try {
      const photo = await this.prisma.$transaction(async (tx) => {
        // Khóa dòng mẫu để hai lần tải cùng lúc không vượt 6 ảnh.
        await tx.$queryRaw`SELECT id FROM ceremony_templates WHERE id = ${id}::uuid FOR UPDATE`;
        const count = await tx.templatePhoto.count({ where: { templateId: id } });
        if (count >= MAX_PHOTOS) throw photoLimit();
        const last = await tx.templatePhoto.findFirst({ where: { templateId: id }, orderBy: { position: 'desc' } });
        return tx.templatePhoto.create({
          data: {
            templateId: id,
            position: (last?.position ?? -1) + 1,
            fileName,
            contentType: kind.contentType,
            sizeBytes: bytes.length,
          },
        });
      });
      return photoResponse(photo);
    } catch (error) {
      await this.photos.remove(fileName);
      throw error;
    }
  }

  async removePhoto(id: string, photoId: string): Promise<void> {
    if (!UUID.test(id) || !UUID.test(photoId)) throw photoNotFound();
    const photo = await this.prisma.templatePhoto.findFirst({ where: { id: photoId, templateId: id } });
    if (!photo) throw photoNotFound();
    await this.prisma.templatePhoto.delete({ where: { id: photoId } });
    await this.photos.remove(photo.fileName);
  }

  async photoFile(photoId: string): Promise<{ bytes: Buffer; contentType: string }> {
    if (!UUID.test(photoId)) throw photoNotFound();
    const photo = await this.prisma.templatePhoto.findUnique({ where: { id: photoId } });
    if (!photo) throw photoNotFound();
    try {
      return { bytes: await this.photos.read(photo.fileName), contentType: photo.contentType };
    } catch {
      throw photoNotFound();
    }
  }

  /** Mẫu cho nhân viên, kể cả mẫu đã ngưng (đơn cũ vẫn trỏ tới). */
  async forCourier(id: string) {
    return toCourierTemplate(await this.find(id));
  }

  private async find(id: string): Promise<TemplateWithPhotos> {
    if (!UUID.test(id)) throw notFound();
    const template = await this.prisma.ceremonyTemplate.findUnique({ where: { id }, include: withPhotos });
    if (!template) throw notFound();
    return template;
  }

  private async ensureNameFree(name: string, exceptId?: string): Promise<void> {
    const existing = await this.prisma.ceremonyTemplate.findFirst({
      where: { name: { equals: name, mode: 'insensitive' }, ...(exceptId ? { NOT: { id: exceptId } } : {}) },
    });
    if (existing) throw nameTaken();
  }
}
