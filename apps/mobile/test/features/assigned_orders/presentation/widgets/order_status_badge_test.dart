import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/order_status_badge.dart';

void main() {
  test('nhãn trạng thái: Đã tới chưa phải đã giao xong, Hoàn thành là xong (Phase 6)', () {
    expect(orderStatusLabel('ARRIVED'), 'Đã tới');
    expect(orderStatusLabel('COMPLETED'), 'Hoàn thành');
    expect(orderStatusLabel('ON_THE_WAY'), 'Đang giao');
  });
}
