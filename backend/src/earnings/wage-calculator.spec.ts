import { computeWage, type WageRateValues } from './wage-calculator';

const RATE: WageRateValues = { firstOrderVnd: 120000, nextOrderVnd: 100000, freeMeters: 15000, perKmVnd: 5000 };

describe('computeWage (specs/011 R2, FR-015)', () => {
  it.each([
    ['0 m', 0, 0],
    ['đúng 15 km', 15000, 0],
    ['15,001 km', 15001, 5],
    ['18,4 km', 18400, 17000],
    ['30 km', 30000, 75000],
  ])('phí km với %s', (_label, meters, kmFee) => {
    expect(computeWage({ firstOfDay: false, meters, rate: RATE })).toEqual({
      orderFeeVnd: 100000,
      kmFeeVnd: kmFee,
      totalVnd: 100000 + kmFee,
      missingKm: false,
    });
  });

  it('đơn đầu ngày nhận mức đơn đầu', () => {
    expect(computeWage({ firstOfDay: true, meters: 12000, rate: RATE })).toEqual({
      orderFeeVnd: 120000,
      kmFeeVnd: 0,
      totalVnd: 120000,
      missingKm: false,
    });
  });

  it('thiếu km: phí km 0 và đánh dấu thiếu km', () => {
    expect(computeWage({ firstOfDay: false, meters: null, rate: RATE })).toEqual({
      orderFeeVnd: 100000,
      kmFeeVnd: 0,
      totalVnd: 100000,
      missingKm: true,
    });
  });

  it('làm tròn tới đồng và theo bảng giá khác mặc định', () => {
    const rate = { firstOrderVnd: 150000, nextOrderVnd: 110000, freeMeters: 10000, perKmVnd: 3333 };
    // 10,333 km vượt 333 m × 3.333đ/km = 1.109,889 → 1.110đ
    expect(computeWage({ firstOfDay: false, meters: 10333, rate })).toMatchObject({ kmFeeVnd: 1110, totalVnd: 111110 });
    expect(computeWage({ firstOfDay: true, meters: 0, rate }).orderFeeVnd).toBe(150000);
  });
});
