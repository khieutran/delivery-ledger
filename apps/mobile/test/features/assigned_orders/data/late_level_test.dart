import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/late_level.dart';

CourierOrder order({String time = '09:10'}) => CourierOrder.fromJson({
  'id': '1',
  'code': 'DH1',
  'status': 'CONTACTED',
  'address': '1 Lê Lợi',
  'district': 'Quận 1',
  'ceremonyDate': '2026-11-11',
  'ceremonyTime': time,
});

/// Giờ Việt Nam [h]:[m]:[s] ngày 11/11/2026, biểu diễn bằng giờ UTC.
DateTime vn(int h, int m, [int s = 0]) => DateTime.utc(2026, 11, 11, h - 7, m, s);

LateLevel at(DateTime now, {String time = '09:10', String status = 'CONTACTED', int lateMinutes = 30}) =>
    lateLevel(order(time: time), status: status, now: now, lateMinutes: lateMinutes);

void main() {
  test('còn xa hơn ngưỡng thì không cảnh báo', () {
    expect(at(vn(8, 39, 59)).kind, LateKind.none);
  });

  test('đúng mốc giờ hẹn trừ ngưỡng thì gần trễ, số phút làm tròn lên', () {
    expect(at(vn(8, 40)), const LateLevel(LateKind.soon, 30));
    expect(at(vn(9, 0, 50)), const LateLevel(LateKind.soon, 10));
    expect(at(vn(9, 9, 59)), const LateLevel(LateKind.soon, 1));
  });

  test('tới giờ hẹn là trễ, tối thiểu 1 phút, sau đó làm tròn xuống', () {
    expect(at(vn(9, 10)), const LateLevel(LateKind.late, 1));
    expect(at(vn(9, 20, 40)), const LateLevel(LateKind.late, 10));
    expect(at(vn(11, 15)), const LateLevel(LateKind.late, 125));
  });

  test('đang chạy vẫn cảnh báo; đã tới, đã hủy hoặc không có giờ hẹn thì không', () {
    expect(at(vn(9, 15), status: 'ON_THE_WAY').kind, LateKind.late);
    expect(at(vn(9, 15), status: 'ARRIVED').kind, LateKind.none);
    expect(at(vn(9, 15), status: 'CANCELLED').kind, LateKind.none);
    expect(at(vn(9, 15), time: '').kind, LateKind.none);
  });

  test('ngưỡng theo cài đặt của công ty', () {
    expect(at(vn(8, 15), lateMinutes: 60), const LateLevel(LateKind.soon, 55));
    expect(at(vn(8, 15), lateMinutes: 10).kind, LateKind.none);
  });

  test('giờ máy để múi giờ khác vẫn tính theo giờ Việt Nam', () {
    final local = vn(9, 0).toLocal();
    expect(at(local), const LateLevel(LateKind.soon, 10));
  });
}
