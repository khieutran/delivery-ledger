import { asObject, invalidInput, UUID } from '../../common/input';
import type { Run, RunPhoto } from '../../generated/prisma/client';

/** Quãng đường tối đa một chặng: 500 km. */
export const MAX_METERS = 500_000;
/** Ảnh tới nơi sau giải mã tối đa 1,5 MB. */
export const MAX_PHOTO_BYTES = 1_500_000;
const MAX_POINTS = 500;
const GPS_STATES = ['OK', 'GAP', 'NONE'] as const;
export type GpsState = (typeof GPS_STATES)[number];

function instant(value: unknown, label: string): Date {
  const date = typeof value === 'string' ? new Date(value) : new Date(NaN);
  if (Number.isNaN(date.getTime())) throw invalidInput(`${label} không hợp lệ`);
  return date;
}

function meters(value: unknown, label: string): number | null {
  if (value === null || value === undefined) return null;
  if (typeof value !== 'number' || !Number.isInteger(value) || value < 0 || value > MAX_METERS) {
    throw invalidInput(`${label} phải từ 0 tới 500 km`);
  }
  return value;
}

function coordinate(value: unknown, limit: number, label: string): number {
  if (typeof value !== 'number' || !Number.isFinite(value) || Math.abs(value) > limit) {
    throw invalidInput(`${label} không hợp lệ`);
  }
  return value;
}

function optionalCoordinate(value: unknown, limit: number, label: string): number | null {
  return value === undefined || value === null ? null : coordinate(value, limit, label);
}

export function parseRunId(value: string): string | null {
  return UUID.test(value) ? value : null;
}

export interface StartInput {
  id: string;
  orderId: string;
  startedAt: Date;
}

export function parseStartInput(body: unknown): StartInput {
  const input = asObject(body);
  if (typeof input.id !== 'string' || !UUID.test(input.id)) throw invalidInput('Mã lượt chạy không hợp lệ');
  if (typeof input.orderId !== 'string' || !UUID.test(input.orderId)) throw invalidInput('Thiếu đơn');
  return { id: input.id.toLowerCase(), orderId: input.orderId, startedAt: instant(input.startedAt, 'Giờ xuất phát') };
}

export interface PointInput {
  seq: number;
  lat: number;
  lng: number;
  accuracy: number;
  recordedAt: Date;
}

export function parsePointsInput(body: unknown): PointInput[] {
  const input = asObject(body);
  if (!Array.isArray(input.points) || input.points.length === 0 || input.points.length > MAX_POINTS) {
    throw invalidInput(`Gửi từ 1 tới ${MAX_POINTS} điểm mỗi lần`);
  }
  return input.points.map((raw) => {
    const point = asObject(raw);
    if (typeof point.seq !== 'number' || !Number.isInteger(point.seq) || point.seq < 0) {
      throw invalidInput('Số thứ tự điểm không hợp lệ');
    }
    const accuracy = point.accuracy;
    if (typeof accuracy !== 'number' || !Number.isFinite(accuracy) || accuracy < 0) {
      throw invalidInput('Độ chính xác không hợp lệ');
    }
    return {
      seq: point.seq,
      lat: coordinate(point.lat, 90, 'Vĩ độ'),
      lng: coordinate(point.lng, 180, 'Kinh độ'),
      accuracy,
      recordedAt: instant(point.recordedAt, 'Thời điểm ghi'),
    };
  });
}

export interface ArriveInput {
  arrivedAt: Date;
  gpsMeters: number | null;
  editedMeters: number | null;
  gpsState: GpsState;
  photo: { bytes: Buffer; takenAt: Date; lat: number | null; lng: number | null; accuracy: number | null };
}

/** Ảnh JPEG gửi dạng base64, tối đa 1,5 MB; [label] dùng trong thông báo lỗi. */
export function jpegBytes(value: unknown, label = 'ảnh tới nơi'): Buffer {
  if (typeof value !== 'string' || !value) throw invalidInput(`Thiếu ${label}`);
  const bytes = Buffer.from(value, 'base64');
  if (bytes.length > MAX_PHOTO_BYTES) throw invalidInput('Ảnh quá 1,5 MB');
  const isJpeg =
    bytes.length > 4 &&
    bytes[0] === 0xff &&
    bytes[1] === 0xd8 &&
    bytes[2] === 0xff &&
    bytes[bytes.length - 2] === 0xff &&
    bytes[bytes.length - 1] === 0xd9;
  if (!isJpeg) throw invalidInput(`${label[0].toUpperCase()}${label.slice(1)} phải là ảnh JPEG`);
  return bytes;
}

export function parseArriveInput(body: unknown): ArriveInput {
  const input = asObject(body);
  const gpsState = input.gpsState;
  if (typeof gpsState !== 'string' || !(GPS_STATES as readonly string[]).includes(gpsState)) {
    throw invalidInput('Trạng thái GPS không hợp lệ');
  }
  const gpsMeters = meters(input.gpsMeters, 'Km GPS');
  const editedMeters = meters(input.editedMeters, 'Km đã sửa');
  // Không có GPS thì nhân viên phải tự nhập km (FR-008).
  if (gpsMeters === null && editedMeters === null) throw invalidInput('Cần nhập số km của chặng');
  if (input.photo === undefined || input.photo === null) throw invalidInput('Thiếu ảnh tới nơi');
  const photo = asObject(input.photo);
  return {
    arrivedAt: instant(input.arrivedAt, 'Giờ tới nơi'),
    gpsMeters,
    editedMeters,
    gpsState: gpsState as GpsState,
    photo: {
      bytes: jpegBytes(photo.data),
      takenAt: instant(photo.takenAt, 'Giờ chụp'),
      lat: optionalCoordinate(photo.lat, 90, 'Vĩ độ ảnh'),
      lng: optionalCoordinate(photo.lng, 180, 'Kinh độ ảnh'),
      accuracy: photo.accuracy === undefined || photo.accuracy === null ? null : Number(photo.accuracy) || 0,
    },
  };
}

/** Nhân viên sửa km: chỉ số mét. */
export function parseKmEdit(body: unknown): number {
  const input = asObject(body);
  const value = meters(input.editedMeters, 'Km đã sửa');
  if (value === null) throw invalidInput('Thiếu số km');
  return value;
}

/** Quản lý sửa km: số mét kèm lý do 3–200 ký tự. */
export function parseManagerKmEdit(body: unknown): { editedMeters: number; reason: string } {
  const editedMeters = parseKmEdit(body);
  const reason = asObject(body).reason;
  const text = typeof reason === 'string' ? reason.trim() : '';
  if (text.length < 3 || text.length > 200) throw invalidInput('Lý do sửa km từ 3 tới 200 ký tự');
  return { editedMeters, reason: text };
}

/** Lượt chạy chưa hủy gần nhất của đơn, để gắn vào đơn trả ra API. */
export const LIVE_RUN = {
  where: { cancelledAt: null },
  include: { photo: true },
  orderBy: { startedAt: 'desc' },
  take: 1,
} as const;

/** Lượt chạy trả ra API; km tính bằng mét. */
export function toRun(run: Run & { photo: RunPhoto | null }) {
  return {
    id: run.id,
    orderId: run.orderId,
    startedAt: run.startedAt.toISOString(),
    arrivedAt: run.arrivedAt?.toISOString() ?? null,
    cancelledAt: run.cancelledAt?.toISOString() ?? null,
    cancelReason: run.cancelReason,
    gpsMeters: run.gpsMeters,
    editedMeters: run.editedMeters,
    editReason: run.editReason,
    gpsState: run.gpsState,
    hasPhoto: run.photo !== null,
    photoTakenAt: run.photo?.takenAt.toISOString() ?? null,
    photoLat: run.photo?.lat ?? null,
    photoLng: run.photo?.lng ?? null,
  };
}
