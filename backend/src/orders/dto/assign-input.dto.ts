import { asObject, invalidInput, UUID } from '../../common/input';
import { DATE } from './order-query.dto';

/** Mỗi lần chia tối đa bằng số đơn có thể chọn trên một màn danh sách. */
export const MAX_ASSIGN = 200;

function orderIds(value: unknown): string[] {
  if (!Array.isArray(value) || value.length === 0 || value.length > MAX_ASSIGN) {
    throw invalidInput(`Chọn từ 1 tới ${MAX_ASSIGN} đơn`);
  }
  if (!value.every((id) => typeof id === 'string' && UUID.test(id))) throw invalidInput('Mã đơn không hợp lệ');
  return [...new Set(value as string[])];
}

export function parseAssignInput(body: unknown): { orderIds: string[]; assigneeId: string } {
  const input = asObject(body);
  const assigneeId = input.assigneeId;
  if (typeof assigneeId !== 'string' || !UUID.test(assigneeId)) throw invalidInput('Chưa chọn nhân viên');
  return { orderIds: orderIds(input.orderIds), assigneeId };
}

export function parseUnassignInput(body: unknown): { orderIds: string[] } {
  return { orderIds: orderIds(asObject(body).orderIds) };
}

/** `dates` lặp được trong query, mỗi giá trị dạng YYYY-MM-DD. */
export function parseAssigneeDates(query: Record<string, unknown>): string[] {
  const raw = query.dates === undefined ? [] : Array.isArray(query.dates) ? query.dates : [query.dates];
  const dates = raw.map(String);
  if (!dates.every((date) => DATE.test(date) && !Number.isNaN(Date.parse(date)))) {
    throw invalidInput('Ngày phải có dạng YYYY-MM-DD');
  }
  return dates;
}

/** `orderIds=a,b` (hoặc lặp lại) để kèm nhãn lịch trong hộp chia đơn (specs/014 US3); không có thì rỗng. */
export function parseAssigneeOrderIds(query: Record<string, unknown>): string[] {
  if (query.orderIds === undefined) return [];
  const raw = (Array.isArray(query.orderIds) ? query.orderIds : [query.orderIds])
    .flatMap((value) => String(value).split(','))
    .filter((value) => value !== '');
  if (raw.length > MAX_ASSIGN) throw invalidInput(`Chọn từ 1 tới ${MAX_ASSIGN} đơn`);
  if (!raw.every((id) => UUID.test(id))) throw invalidInput('Mã đơn không hợp lệ');
  return [...new Set(raw)];
}
