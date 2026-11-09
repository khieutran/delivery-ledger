import { asObject, invalidInput, UUID } from '../../common/input';
import { DATE } from '../../orders/dto/order-query.dto';

const DAY_MS = 86_400_000;
/** Giờ Việt Nam so với UTC, dùng để biết "hôm nay" theo ngày làm việc. */
const VN_OFFSET_MS = 7 * 3_600_000;
const DEFAULT_DAYS = 30;

function businessDay(offsetDays = 0): string {
  return new Date(Date.now() + VN_OFFSET_MS + offsetDays * DAY_MS).toISOString().slice(0, 10);
}

function date(value: unknown, label: string, fallback: string): string {
  if (value === undefined || value === '') return fallback;
  if (typeof value !== 'string' || !DATE.test(value) || Number.isNaN(Date.parse(value))) {
    throw invalidInput(`${label} phải có dạng YYYY-MM-DD`);
  }
  return value;
}

/** Mặc định từ hôm nay tới 30 ngày sau. */
export function parseCourierRange(query: Record<string, unknown>): { from: string; to: string } {
  return {
    from: date(query.from, 'Từ ngày', businessDay()),
    to: date(query.to, 'Đến ngày', businessDay(DEFAULT_DAYS)),
  };
}

export interface ContactInput {
  clientId: string;
  result: 'REACHED' | 'NOT_REACHED';
  phone: string;
  note: string;
  recordedAt: Date;
}

export const MAX_NOTE = 500;
const MIN_REASON = 3;

/** Lý do từ chối bắt buộc, để quản lý biết vì sao đơn bị trả về. */
export function parseRejectInput(body: unknown): { reason: string } {
  const reason = asObject(body).reason;
  if (typeof reason !== 'string') throw invalidInput('Cần ghi lý do từ chối');
  const trimmed = reason.trim();
  if (trimmed.length < MIN_REASON || trimmed.length > MAX_NOTE) {
    throw invalidInput(`Lý do từ chối từ ${MIN_REASON} tới ${MAX_NOTE} ký tự`);
  }
  return { reason: trimmed };
}

export function parseContactInput(body: unknown): ContactInput {
  const input = asObject(body);
  if (typeof input.clientId !== 'string' || !UUID.test(input.clientId)) throw invalidInput('Mã bản ghi không hợp lệ');
  if (input.result !== 'REACHED' && input.result !== 'NOT_REACHED') throw invalidInput('Kết quả gọi không hợp lệ');
  if (typeof input.phone !== 'string' || !input.phone.trim()) throw invalidInput('Thiếu số đã gọi');
  const note = input.note === undefined || input.note === null ? '' : input.note;
  if (typeof note !== 'string') throw invalidInput('Ghi chú không hợp lệ');
  if (note.length > MAX_NOTE) throw invalidInput(`Ghi chú tối đa ${MAX_NOTE} ký tự`);
  const recordedAt = typeof input.recordedAt === 'string' ? new Date(input.recordedAt) : new Date(NaN);
  if (Number.isNaN(recordedAt.getTime())) throw invalidInput('Thời điểm gọi không hợp lệ');
  return {
    clientId: input.clientId.toLowerCase(),
    result: input.result,
    phone: input.phone.trim(),
    note: note.trim(),
    recordedAt,
  };
}
