import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/core/utils/fee_calculator.dart';

void main() {
  test('đơn đầu 120k, các đơn sau 100k', () {
    expect(FeeCalculator.calculateOrderFee(1), 120000);
    expect(FeeCalculator.calculateOrderFee(2), 100000);
  });

  test('miễn phí 15 km đầu, sau đó 5.000đ/km', () {
    expect(FeeCalculator.calculateDistanceFee(15), 0);
    expect(FeeCalculator.calculateDistanceFee(20), 25000);
    expect(FeeCalculator.calculateDistanceFee(15.5), 2500);
  });

  test('tổng thu nhập gồm tiền đơn, tiền km và tip', () {
    expect(
      FeeCalculator.calculateTotalIncome(orderSequence: 1, distanceKm: 20, tip: 50000),
      195000,
    );
  });
}
