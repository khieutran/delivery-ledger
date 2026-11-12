import { asObject, invalidInput, money } from '../../common/input';
import { DATE } from '../../orders/dto/order-query.dto';

export interface WageRateInput {
  firstOrderVnd: number;
  nextOrderVnd: number;
  freeMeters: number;
  perKmVnd: number;
  /** Ngày hiệu lực dạng `yyyy-MM-dd`. */
  effectiveFrom: string;
}

/** Hôm nay theo giờ Việt Nam, dạng `yyyy-MM-dd`. */
export const vnTodayText = () => new Date(Date.now() + 7 * 3600_000).toISOString().slice(0, 10);

/** Mức giá mới: tiền nguyên VND không âm, km miễn phí tối đa một chữ số thập phân, hiệu lực không trước hôm nay. */
export function parseWageRateInput(body: unknown): WageRateInput {
  const input = asObject(body);
  const firstOrderVnd = money(input.firstOrderVnd, 'Phí đơn đầu ngày');
  const nextOrderVnd = money(input.nextOrderVnd, 'Phí đơn sau');
  const freeMeters = money(input.freeMeters, 'Km miễn phí');
  if (freeMeters % 100 !== 0) throw invalidInput('Km miễn phí tối đa một chữ số thập phân');
  const perKmVnd = money(input.perKmVnd, 'Tiền mỗi km');
  const effectiveFrom = input.effectiveFrom;
  if (
    typeof effectiveFrom !== 'string' ||
    !DATE.test(effectiveFrom) ||
    new Date(`${effectiveFrom}T00:00:00.000Z`).toISOString().slice(0, 10) !== effectiveFrom
  ) {
    throw invalidInput('Ngày hiệu lực phải có dạng YYYY-MM-DD');
  }
  if (effectiveFrom < vnTodayText()) throw invalidInput('Ngày hiệu lực không được trước hôm nay');
  return { firstOrderVnd, nextOrderVnd, freeMeters, perKmVnd, effectiveFrom };
}
