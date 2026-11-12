import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { Prisma } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { PhotoStore } from '../runs/photo-store';
import {
  type CompleteInput,
  dueOf,
  MAX_REPORT_PHOTOS,
  type PhotoInput,
  REQUIRED_KINDS,
  toPhotoRef,
} from './dto/completion.dto';

const orderNotFound = () => new ApiError(404, 'ORDER_NOT_FOUND', 'Đơn không còn được giao cho bạn');
const orderNotArrived = () => new ApiError(409, 'ORDER_NOT_ARRIVED', 'Chỉ hoàn thành được đơn đã tới nơi');
const alreadyCompleted = () => new ApiError(409, 'ORDER_ALREADY_COMPLETED', 'Đơn đã được hoàn thành');
const photoNotFound = () => new ApiError(404, 'PHOTO_NOT_FOUND', 'Không có ảnh này');
const photosMissing = (message: string) => new ApiError(400, 'PHOTOS_MISSING', message);
const paymentInvalid = (message: string) => new ApiError(400, 'PAYMENT_INVALID', message);

const KIND_LABEL: Record<string, string> = { BEFORE: 'Ảnh trước', AFTER: 'Ảnh sau', OVERVIEW: 'Ảnh toàn cảnh' };

function isUniqueViolation(error: unknown): boolean {
  return error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2002';
}

/** Việc chạy thêm trong cùng giao dịch khi một đơn hoàn thành (tính công, Phase 6 US2). */
export type CompletionHook = (tx: Prisma.TransactionClient, order: { id: string; assigneeId: string }) => Promise<void>;

@Injectable()
export class CompletionsService {
  private readonly hooks: CompletionHook[] = [];

  constructor(
    private readonly prisma: PrismaService,
    private readonly photos: PhotoStore,
  ) {}

  onCompleted(hook: CompletionHook): void {
    this.hooks.push(hook);
  }

  /** Đơn của chính nhân viên; đơn của người khác coi như không có. */
  private async ownOrder(courierId: string, orderId: string) {
    const order = await this.prisma.order.findUnique({ where: { id: orderId } });
    if (!order || order.assigneeId !== courierId) throw orderNotFound();
    return order;
  }

  /** Lưu một ảnh; gửi lại cùng mã trả ảnh đã có với `created` = false. */
  async uploadPhoto(
    courierId: string,
    orderId: string,
    input: PhotoInput,
  ): Promise<{ created: boolean; photo: ReturnType<typeof toPhotoRef> }> {
    const existing = await this.prisma.completionPhoto.findUnique({ where: { id: input.id } });
    if (existing) {
      if (existing.courierId !== courierId || existing.orderId !== orderId) throw orderNotFound();
      return { created: false, photo: toPhotoRef(existing) };
    }
    const order = await this.ownOrder(courierId, orderId);
    if (order.status !== 'ARRIVED') throw orderNotArrived();
    const fileName = await this.photos.save(input.bytes);
    try {
      const photo = await this.prisma.completionPhoto.create({
        data: {
          id: input.id,
          orderId,
          courierId,
          kind: input.kind,
          fileName,
          takenAt: input.takenAt,
          lat: input.lat,
          lng: input.lng,
          accuracy: input.accuracy,
          sizeBytes: input.bytes.length,
        },
      });
      return { created: true, photo: toPhotoRef(photo) };
    } catch (error) {
      await this.photos.remove(fileName);
      if (isUniqueViolation(error)) return this.uploadPhoto(courierId, orderId, input);
      throw error;
    }
  }

  /** Hoàn thành đơn (FR-001…FR-003). Gửi lại cùng mã trả kết quả cũ. */
  async complete(courierId: string, orderId: string, input: CompleteInput): Promise<void> {
    const same = await this.prisma.orderCompletion.findUnique({ where: { id: input.id } });
    if (same) {
      if (same.courierId !== courierId || same.orderId !== orderId) throw orderNotFound();
      return;
    }
    await this.prisma.$transaction(async (tx) => {
      // Khóa đơn để hai lần gửi cùng lúc không cùng qua kiểm tra.
      await tx.$queryRaw`SELECT id FROM orders WHERE id = ${orderId}::uuid FOR UPDATE`;
      const order = await tx.order.findUnique({ where: { id: orderId } });
      if (!order || order.assigneeId !== courierId) throw orderNotFound();
      if (order.status === 'COMPLETED') throw alreadyCompleted();
      if (order.status !== 'ARRIVED') throw orderNotArrived();

      const ids = [...input.photoIds, ...(input.transferPhotoId ? [input.transferPhotoId] : [])];
      const photos = await tx.completionPhoto.findMany({ where: { id: { in: ids }, orderId, courierId } });
      const report = photos.filter((photo) => input.photoIds.includes(photo.id) && photo.kind !== 'TRANSFER');
      if (report.length !== input.photoIds.length) throw photosMissing('Có ảnh chưa gửi lên hoặc không thuộc đơn này');
      const missing = REQUIRED_KINDS.filter((kind) => !report.some((photo) => photo.kind === kind));
      if (missing.length) throw photosMissing(`Còn thiếu: ${missing.map((kind) => KIND_LABEL[kind]).join(', ')}`);
      if (report.length > MAX_REPORT_PHOTOS) throw photosMissing(`Tối đa ${MAX_REPORT_PHOTOS} ảnh báo cáo`);

      const due = dueOf(order);
      let cash = 0;
      let transfer = 0;
      if (input.method === 'NONE') {
        if (due > 0) throw paymentInvalid('Đơn còn phải thu, chọn Tiền mặt hoặc Chuyển khoản');
      } else if (input.method === 'CASH') {
        cash = input.cashVnd;
        if (cash !== due && !input.note) throw paymentInvalid('Tiền mặt khác số còn phải thu, ghi lý do');
      } else {
        const shot = photos.find((photo) => photo.id === input.transferPhotoId && photo.kind === 'TRANSFER');
        if (!shot) throw paymentInvalid('Cần ảnh màn hình chuyển khoản của khách');
        const settings = await tx.companySettings.findUnique({ where: { id: 1 } });
        if (!settings?.bankBin || !settings.bankAccount) throw paymentInvalid('Công ty chưa cài tài khoản nhận tiền');
        transfer = due;
      }

      await tx.orderCompletion.create({
        data: {
          id: input.id,
          orderId,
          courierId,
          completedAt: input.completedAt,
          dueVnd: due,
          method: input.method,
          cashVnd: cash,
          transferVnd: transfer,
          note: input.note,
        },
      });
      await tx.completionPhoto.updateMany({ where: { id: { in: ids } }, data: { completionId: input.id } });
      await tx.order.update({ where: { id: orderId }, data: { status: 'COMPLETED' } });
      await tx.orderEvent.create({
        data: { orderId, type: 'COMPLETED', actorId: courierId, recordedAt: input.completedAt },
      });
      for (const hook of this.hooks) await hook(tx, { id: orderId, assigneeId: courierId });
    });
  }

  /** Byte ảnh cho quản lý hoặc nhân viên đang giữ đơn. */
  async photoFile(user: { id: string; role: string }, photoId: string): Promise<Buffer> {
    const photo = await this.prisma.completionPhoto.findUnique({ where: { id: photoId }, include: { order: true } });
    if (!photo) throw photoNotFound();
    if (user.role !== 'ADMIN' && photo.order.assigneeId !== user.id) throw photoNotFound();
    try {
      return await this.photos.read(photo.fileName);
    } catch {
      throw photoNotFound();
    }
  }
}
