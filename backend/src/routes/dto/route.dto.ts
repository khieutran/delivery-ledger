import { asObject, invalidInput, UUID } from '../../common/input';
import { DATE } from '../../orders/dto/order-query.dto';

export function parseDay(value: unknown): string {
  if (typeof value !== 'string' || !DATE.test(value) || Number.isNaN(Date.parse(value))) {
    throw invalidInput('Ngày phải có dạng YYYY-MM-DD');
  }
  return value;
}

export function parseConfirmInput(body: unknown): { day: string; orderIds: string[] } {
  const input = asObject(body);
  const ids = input.orderIds;
  if (!Array.isArray(ids) || !ids.every((id) => typeof id === 'string' && UUID.test(id))) {
    throw invalidInput('Danh sách đơn không hợp lệ');
  }
  if (new Set(ids).size !== ids.length) throw invalidInput('Danh sách đơn bị trùng');
  return { day: parseDay(input.day), orderIds: ids as string[] };
}

export function parseCourierId(value: unknown): string {
  if (typeof value !== 'string' || !UUID.test(value)) throw invalidInput('Chưa chọn nhân viên');
  return value;
}
