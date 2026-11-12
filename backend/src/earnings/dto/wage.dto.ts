import type { OrderWage, WageRate } from '../../generated/prisma/client';

/** Công một đơn như nhân viên thấy (specs/011 contracts/api.md). */
export function toCourierWage(wage: OrderWage) {
  return {
    firstOfDay: wage.firstOfDay,
    meters: wage.meters,
    missingKm: wage.missingKm,
    orderFeeVnd: wage.orderFeeVnd,
    kmFeeVnd: wage.kmFeeVnd,
    totalVnd: wage.totalVnd,
    shiftId: wage.shiftId,
  };
}

export const toRate = (rate: WageRate) => ({
  id: rate.id,
  firstOrderVnd: rate.firstOrderVnd,
  nextOrderVnd: rate.nextOrderVnd,
  freeMeters: rate.freeMeters,
  perKmVnd: rate.perKmVnd,
  effectiveFrom: rate.effectiveFrom.toISOString().slice(0, 10),
});

/** Công một đơn như quản lý thấy: kèm mức giá đã áp dụng và ghi chú thay đổi sau khi chốt ca. */
export function toManagerWage(wage: OrderWage & { rate: WageRate }) {
  return { ...toCourierWage(wage), note: wage.note, rate: toRate(wage.rate) };
}
