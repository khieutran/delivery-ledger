import { Injectable } from '@nestjs/common';
import { ApiError } from '../common/api-error';
import { Prisma, type run_cancel_reason } from '../generated/prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { type ArriveInput, type PointInput, type StartInput, parseRunId, toRun } from './dto/run.dto';
import { PhotoStore } from './photo-store';

const runNotFound = () => new ApiError(404, 'RUN_NOT_FOUND', 'Không có lượt chạy này');
const orderNotFound = () => new ApiError(404, 'ORDER_NOT_FOUND', 'Đơn không còn được giao cho bạn');
const orderCancelled = () => new ApiError(409, 'ORDER_CANCELLED', 'Đơn đã bị hủy');
const orderNotReady = () => new ApiError(409, 'ORDER_NOT_READY', 'Chỉ xuất phát được đơn đã liên hệ');
const runActive = () => new ApiError(409, 'RUN_ACTIVE', 'Đang chạy một đơn khác, tới nơi hoặc hủy xuất phát trước');
const runClosed = () => new ApiError(409, 'RUN_CLOSED', 'Lượt chạy đã bị hủy');
const runArrived = () => new ApiError(409, 'RUN_ARRIVED', 'Đơn đã tới nơi, không hủy xuất phát được');
const runNotArrived = () => new ApiError(409, 'RUN_NOT_ARRIVED', 'Chỉ sửa km khi đơn đã tới nơi');
const kmLocked = () => new ApiError(409, 'KM_LOCKED', 'Chỉ sửa km trong ngày giao; nhờ quản lý sửa giúp');

/** Ngày theo giờ Việt Nam (YYYY-MM-DD) của một thời điểm. */
function vnDay(time: Date): string {
  return new Date(time.getTime() + 7 * 3600_000).toISOString().slice(0, 10);
}

const WITH_PHOTO = { photo: true } satisfies Prisma.RunInclude;

/** Lỗi trùng của chỉ mục "một lượt mở mỗi nhân viên" khi hai yêu cầu tới cùng lúc. */
function isUniqueViolation(error: unknown): boolean {
  return error instanceof Prisma.PrismaClientKnownRequestError && error.code === 'P2002';
}

/** Việc chạy thêm trong cùng giao dịch khi km của đơn đổi (tính lại công, Phase 6 US2). */
export type KmEditedHook = (tx: Prisma.TransactionClient, orderId: string, actorId: string) => Promise<void>;

@Injectable()
export class RunsService {
  private readonly kmHooks: KmEditedHook[] = [];

  onKmEdited(hook: KmEditedHook): void {
    this.kmHooks.push(hook);
  }

  constructor(
    private readonly prisma: PrismaService,
    private readonly photos: PhotoStore,
  ) {}

  /** Lượt của chính nhân viên; lượt của người khác coi như không có. */
  private async own(courierId: string, runId: string) {
    const id = parseRunId(runId);
    const run = id ? await this.prisma.run.findUnique({ where: { id }, include: WITH_PHOTO }) : null;
    if (!run || run.courierId !== courierId) throw runNotFound();
    return run;
  }

  /** Xuất phát. Gửi lại cùng id trả lượt cũ với `created` = false. */
  async start(courierId: string, input: StartInput) {
    const existing = await this.prisma.run.findUnique({ where: { id: input.id }, include: WITH_PHOTO });
    if (existing) {
      if (existing.courierId !== courierId) throw runNotFound();
      return { created: false, run: toRun(existing) };
    }
    try {
      const run = await this.prisma.$transaction(async (tx) => {
        const order = await tx.order.findUnique({ where: { id: input.orderId } });
        if (!order || order.assigneeId !== courierId) throw orderNotFound();
        if (order.status === 'CANCELLED') throw orderCancelled();
        if (order.status !== 'CONTACTED') throw orderNotReady();
        const open = await tx.run.findFirst({ where: { courierId, arrivedAt: null, cancelledAt: null } });
        if (open) throw runActive();
        const created = await tx.run.create({
          data: { id: input.id, orderId: order.id, courierId, startedAt: input.startedAt },
          include: WITH_PHOTO,
        });
        await tx.order.update({ where: { id: order.id }, data: { status: 'ON_THE_WAY' } });
        await tx.orderEvent.create({
          data: { orderId: order.id, type: 'RUN_STARTED', actorId: courierId, recordedAt: input.startedAt },
        });
        return created;
      });
      return { created: true, run: toRun(run) };
    } catch (error) {
      if (isUniqueViolation(error)) throw runActive();
      throw error;
    }
  }

  /** Điểm vị trí theo lô; trùng số thứ tự thì bỏ qua. Lượt đã đóng vẫn nhận để giữ đủ quãng đường. */
  async addPoints(courierId: string, runId: string, points: PointInput[]): Promise<void> {
    const run = await this.own(courierId, runId);
    await this.prisma.runPoint.createMany({
      data: points.map((point) => ({ runId: run.id, ...point })),
      skipDuplicates: true,
    });
  }

  /** Tới nơi: lưu ảnh, km, chuyển đơn sang Đã tới. Gửi lại khi đã tới trả lượt cũ. */
  async arrive(courierId: string, runId: string, input: ArriveInput) {
    const run = await this.own(courierId, runId);
    if (run.arrivedAt) return toRun(run);
    if (run.cancelledAt) throw runClosed();
    const fileName = await this.photos.save(input.photo.bytes);
    try {
      const arrived = await this.prisma.$transaction(async (tx) => {
        await tx.runPhoto.create({
          data: {
            runId: run.id,
            fileName,
            takenAt: input.photo.takenAt,
            lat: input.photo.lat,
            lng: input.photo.lng,
            accuracy: input.photo.accuracy,
            sizeBytes: input.photo.bytes.length,
          },
        });
        const updated = await tx.run.update({
          where: { id: run.id },
          data: {
            arrivedAt: input.arrivedAt,
            gpsMeters: input.gpsMeters,
            editedMeters: input.editedMeters,
            gpsState: input.gpsState,
          },
          include: WITH_PHOTO,
        });
        await tx.order.updateMany({ where: { id: run.orderId, status: 'ON_THE_WAY' }, data: { status: 'ARRIVED' } });
        await tx.orderEvent.create({
          data: { orderId: run.orderId, type: 'ARRIVED', actorId: courierId, recordedAt: input.arrivedAt },
        });
        return updated;
      });
      return toRun(arrived);
    } catch (error) {
      await this.photos.remove(fileName);
      throw error;
    }
  }

  /** Hủy xuất phát: đơn về Đã liên hệ. Hủy lại trả lượt cũ. */
  async cancel(courierId: string, runId: string) {
    const run = await this.own(courierId, runId);
    if (run.cancelledAt) return toRun(run);
    if (run.arrivedAt) throw runArrived();
    const now = new Date();
    const cancelled = await this.prisma.$transaction(async (tx) => {
      const updated = await tx.run.update({
        where: { id: run.id },
        data: { cancelledAt: now, cancelReason: 'COURIER' },
        include: WITH_PHOTO,
      });
      await tx.order.updateMany({ where: { id: run.orderId, status: 'ON_THE_WAY' }, data: { status: 'CONTACTED' } });
      await tx.orderEvent.create({
        data: { orderId: run.orderId, type: 'RUN_CANCELLED', actorId: courierId, recordedAt: now },
      });
      return updated;
    });
    return toRun(cancelled);
  }

  /** Nhân viên sửa km của lượt đã tới, chỉ trong ngày tới nơi (giờ Việt Nam). */
  async editKm(courierId: string, runId: string, editedMeters: number) {
    const run = await this.own(courierId, runId);
    if (!run.arrivedAt) throw runNotArrived();
    if (vnDay(run.arrivedAt) !== vnDay(new Date())) throw kmLocked();
    return this.saveKm(run.id, run.orderId, courierId, editedMeters, '');
  }

  /** Quản lý sửa km bất kỳ lúc nào, bắt buộc lý do. */
  async editKmByManager(managerId: string, runId: string, editedMeters: number, reason: string) {
    const id = parseRunId(runId);
    const run = id ? await this.prisma.run.findUnique({ where: { id } }) : null;
    if (!run) throw runNotFound();
    if (!run.arrivedAt) throw runNotArrived();
    return this.saveKm(run.id, run.orderId, managerId, editedMeters, reason);
  }

  private async saveKm(runId: string, orderId: string, actorId: string, editedMeters: number, reason: string) {
    const now = new Date();
    const saved = await this.prisma.$transaction(async (tx) => {
      const updated = await tx.run.update({
        where: { id: runId },
        data: { editedMeters, editedById: actorId, editReason: reason },
        include: WITH_PHOTO,
      });
      await tx.orderEvent.create({
        data: { orderId, type: 'KM_EDITED', actorId, note: reason || `${editedMeters} m`, recordedAt: now },
      });
      for (const hook of this.kmHooks) await hook(tx, orderId, actorId);
      return updated;
    });
    return toRun(saved);
  }

  /** Ảnh tới nơi: quản lý xem mọi ảnh, nhân viên chỉ ảnh lượt của mình. */
  async photo(user: { id: string; role: string }, runId: string): Promise<Buffer> {
    const id = parseRunId(runId);
    const run = id ? await this.prisma.run.findUnique({ where: { id }, include: WITH_PHOTO }) : null;
    if (!run || !run.photo) throw runNotFound();
    if (user.role !== 'ADMIN' && run.courierId !== user.id) throw runNotFound();
    try {
      return await this.photos.read(run.photo.fileName);
    } catch {
      throw runNotFound();
    }
  }

  /** Quản lý chia lại, bỏ chia hoặc hủy đơn: đóng lượt đang mở trong cùng giao dịch. */
  async closeOpenRun(tx: Prisma.TransactionClient, orderId: string, reason: run_cancel_reason): Promise<void> {
    await tx.run.updateMany({
      where: { orderId, arrivedAt: null, cancelledAt: null },
      data: { cancelledAt: new Date(), cancelReason: reason },
    });
  }
}
