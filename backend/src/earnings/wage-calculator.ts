/** Mức giá công giao áp dụng cho một đơn (một dòng `wage_rates`). */
export interface WageRateValues {
  firstOrderVnd: number;
  nextOrderVnd: number;
  freeMeters: number;
  perKmVnd: number;
}

export interface WageAmounts {
  orderFeeVnd: number;
  kmFeeVnd: number;
  totalVnd: number;
  missingKm: boolean;
}

/**
 * Công giao một đơn (specs/011 R2): phí đơn theo đơn đầu ngày hay đơn sau, cộng phí km vượt mức miễn phí.
 * Km tính theo mét rồi làm tròn tới đồng; thiếu km thì phí km 0 và đánh dấu để quản lý xem. Tiền là số nguyên VND.
 */
export function computeWage(input: { firstOfDay: boolean; meters: number | null; rate: WageRateValues }): WageAmounts {
  const { firstOfDay, meters, rate } = input;
  const orderFeeVnd = firstOfDay ? rate.firstOrderVnd : rate.nextOrderVnd;
  const over = meters === null ? 0 : Math.max(0, meters - rate.freeMeters);
  const kmFeeVnd = Math.round((over * rate.perKmVnd) / 1000);
  return { orderFeeVnd, kmFeeVnd, totalVnd: orderFeeVnd + kmFeeVnd, missingKm: meters === null };
}
