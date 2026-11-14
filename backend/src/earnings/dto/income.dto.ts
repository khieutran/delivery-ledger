import { invalidInput } from '../../common/input';
import { DATE } from '../../orders/dto/order-query.dto';
import { vnTodayText } from './wage-rate.dto';

const MONTH = /^\d{4}-(0[1-9]|1[0-2])$/;

/** Ngày `YYYY-MM-DD` hợp lệ, không sau hôm nay (giờ Việt Nam). */
export function parseIncomeDay(value: unknown): string {
  if (
    typeof value !== 'string' ||
    !DATE.test(value) ||
    Number.isNaN(Date.parse(`${value}T00:00:00Z`)) ||
    new Date(`${value}T00:00:00Z`).toISOString().slice(0, 10) !== value
  ) {
    throw invalidInput('Ngày phải có dạng YYYY-MM-DD');
  }
  if (value > vnTodayText()) throw invalidInput('Không xem được ngày chưa tới');
  return value;
}

/** Tháng `YYYY-MM` hợp lệ, không sau tháng hiện tại (giờ Việt Nam). */
export function parseIncomeMonth(value: unknown): string {
  if (typeof value !== 'string' || !MONTH.test(value)) throw invalidInput('Tháng phải có dạng YYYY-MM');
  if (value > vnTodayText().slice(0, 7)) throw invalidInput('Không xem được tháng chưa tới');
  return value;
}
