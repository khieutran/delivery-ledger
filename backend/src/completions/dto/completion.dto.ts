import { asObject, invalidInput, UUID } from '../../common/input';
import type { CompletionPhoto, OrderCompletion } from '../../generated/prisma/client';
import { jpegBytes } from '../../runs/dto/run.dto';

export const PHOTO_KINDS = ['BEFORE', 'AFTER', 'OVERVIEW', 'EXTRA', 'TRANSFER'] as const;
export type PhotoKind = (typeof PHOTO_KINDS)[number];
/** Ba loại ảnh báo cáo bắt buộc (chủ dự án chốt 2026-11-11). */
export const REQUIRED_KINDS: readonly PhotoKind[] = ['BEFORE', 'AFTER', 'OVERVIEW'];
export const MAX_REPORT_PHOTOS = 5;
const METHODS = ['CASH', 'TRANSFER', 'NONE'] as const;
export type PaymentMethod = (typeof METHODS)[number];
const MAX_NOTE = 200;

function uuid(value: unknown, label: string): string {
  if (typeof value !== 'string' || !UUID.test(value)) throw invalidInput(`${label} không hợp lệ`);
  return value.toLowerCase();
}

function instant(value: unknown, label: string): Date {
  const time = typeof value === 'string' ? new Date(value) : new Date(NaN);
  if (Number.isNaN(time.getTime())) throw invalidInput(`${label} không hợp lệ`);
  return time;
}

function coordinate(value: unknown, min: number, max: number): number | null {
  if (value === undefined || value === null) return null;
  if (typeof value !== 'number' || !Number.isFinite(value) || value < min || value > max) {
    throw invalidInput('Vị trí ảnh không hợp lệ');
  }
  return value;
}

export interface PhotoInput {
  id: string;
  kind: PhotoKind;
  bytes: Buffer;
  takenAt: Date;
  lat: number | null;
  lng: number | null;
  accuracy: number | null;
}

export function parsePhotoInput(body: unknown): PhotoInput {
  const input = asObject(body);
  if (!PHOTO_KINDS.includes(input.kind as PhotoKind)) throw invalidInput('Loại ảnh không hợp lệ');
  return {
    id: uuid(input.id, 'Mã ảnh'),
    kind: input.kind as PhotoKind,
    bytes: jpegBytes(input.data, 'ảnh báo cáo'),
    takenAt: instant(input.takenAt, 'Thời điểm chụp'),
    lat: coordinate(input.lat, -90, 90),
    lng: coordinate(input.lng, -180, 180),
    accuracy: coordinate(input.accuracy, 0, 100_000),
  };
}

export interface CompleteInput {
  id: string;
  completedAt: Date;
  photoIds: string[];
  method: PaymentMethod;
  cashVnd: number;
  note: string;
  transferPhotoId: string | null;
}

export function parseCompleteInput(body: unknown): CompleteInput {
  const input = asObject(body);
  if (!Array.isArray(input.photoIds) || input.photoIds.length > 20) throw invalidInput('Danh sách ảnh không hợp lệ');
  if (!METHODS.includes(input.method as PaymentMethod)) throw invalidInput('Cách trả không hợp lệ');
  const cash = input.cashVnd ?? 0;
  if (typeof cash !== 'number' || !Number.isSafeInteger(cash) || cash < 0) throw invalidInput('Tiền mặt không hợp lệ');
  const note = input.note ?? '';
  if (typeof note !== 'string' || note.trim().length > MAX_NOTE) throw invalidInput(`Ghi chú tối đa ${MAX_NOTE} ký tự`);
  const transfer = input.transferPhotoId;
  return {
    id: uuid(input.id, 'Mã hoàn thành'),
    completedAt: instant(input.completedAt, 'Thời điểm hoàn thành'),
    photoIds: [...new Set(input.photoIds.map((id) => uuid(id, 'Mã ảnh')))],
    method: input.method as PaymentMethod,
    cashVnd: cash,
    note: note.trim(),
    transferPhotoId: transfer === undefined || transfer === null ? null : uuid(transfer, 'Mã ảnh chuyển khoản'),
  };
}

export const toPhotoRef = (photo: Pick<CompletionPhoto, 'id' | 'kind' | 'takenAt'>) => ({
  id: photo.id,
  kind: photo.kind,
  takenAt: photo.takenAt.toISOString(),
});

export function toCompletion(completion: OrderCompletion & { photos: CompletionPhoto[] }) {
  return {
    id: completion.id,
    completedAt: completion.completedAt.toISOString(),
    method: completion.method,
    cashVnd: completion.cashVnd,
    transferVnd: completion.transferVnd,
    note: completion.note,
    reconciliationId: completion.reconciliationId,
    photos: [...completion.photos]
      .sort((a, b) => PHOTO_KINDS.indexOf(a.kind) - PHOTO_KINDS.indexOf(b.kind) || a.takenAt.getTime() - b.takenAt.getTime())
      .map(toPhotoRef),
  };
}

/** Còn phải thu khi giao: giá đơn trừ tiền cọc, không âm (FR-003). */
export const dueOf = (order: { priceVnd: number; depositVnd: number }) => Math.max(0, order.priceVnd - order.depositVnd);

/** Đọc kèm bản hoàn thành và ảnh của đơn. */
export const WITH_COMPLETION = { completion: { include: { photos: true } } } as const;
