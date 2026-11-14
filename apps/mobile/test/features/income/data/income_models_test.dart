import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/income/data/income_models.dart';

/// JSON đúng như máy chủ trả (specs/012 contracts/api.md), dán nguyên mẫu: đọc sai là màn lỗi như Phase 6.
const dayJson = {
  'day': '2026-11-13',
  'wageVnd': 231000,
  'pending': true,
  'orders': [
    {
      'id': 'o1',
      'code': 'DH000140',
      'customerName': 'chị Hồng',
      'completedAt': '2026-11-13T03:12:00.000Z',
      'firstOfDay': true,
      'orderFeeVnd': 120000,
      'kmFeeVnd': 0,
      'meters': 9500,
      'wageVnd': 120000,
      'closed': false,
    },
    {
      'id': 'o2',
      'code': 'DH000141',
      'customerName': 'anh Long',
      'completedAt': null,
      'firstOfDay': false,
      'orderFeeVnd': 100000,
      'kmFeeVnd': 11000,
      'meters': null,
      'wageVnd': 111000,
      'closed': true,
    },
  ],
  'shifts': [
    {'id': 's1', 'closedAt': '2026-11-13T11:45:00.000Z', 'orderCount': 4, 'wageVnd': 431000, 'reconciled': false},
  ],
};

const monthJson = {
  'month': '2026-11',
  'wageVnd': 2099500,
  'orderFeeVnd': 2040000,
  'kmFeeVnd': 59500,
  'orderCount': 19,
  'dayCount': 7,
  'pending': {'orderCount': 2, 'wageVnd': 231000},
  'days': [
    {'day': '2026-11-12', 'status': 'CLOSED'},
    {'day': '2026-11-13', 'status': 'PENDING'},
  ],
  'shifts': [
    {'id': 's1', 'closedAt': '2026-11-12T04:16:00.000Z', 'orderCount': 2, 'wageVnd': 220000, 'reconciled': true},
  ],
};

void main() {
  test('đọc thu nhập ngày như máy chủ trả', () {
    final day = IncomeDay.fromJson(dayJson);
    expect(day.day, '2026-11-13');
    expect(day.wageVnd, 231000);
    expect(day.pending, isTrue);
    expect(day.orders.first.firstOfDay, isTrue);
    expect(day.orders.first.meters, 9500);
    expect(day.orders.first.completedAt, DateTime.utc(2026, 11, 13, 3, 12));
    expect(day.orders.last.completedAt, isNull);
    expect(day.orders.last.meters, isNull);
    expect(day.orders.last.closed, isTrue);
    expect(day.shifts.single.orderCount, 4);
  });

  test('đọc thu nhập tháng như máy chủ trả', () {
    final month = IncomeMonth.fromJson(monthJson);
    expect(month.wageVnd, 2099500);
    expect(month.dayCount, 7);
    expect(month.pendingOrders, 2);
    expect(month.pendingWageVnd, 231000);
    expect(month.days, {'2026-11-12': IncomeDayStatus.closed, '2026-11-13': IncomeDayStatus.pending});
    expect(month.shifts.single.reconciled, isTrue);
  });

  test('tháng trống không lỗi', () {
    final month = IncomeMonth.fromJson(const {'month': '2026-10', 'days': [], 'shifts': []});
    expect(month.wageVnd, 0);
    expect(month.pendingOrders, 0);
    expect(month.days, isEmpty);
  });
}
