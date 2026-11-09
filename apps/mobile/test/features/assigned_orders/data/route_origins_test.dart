import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/route_origins.dart';

CourierOrder order(String id) => CourierOrder.fromJson({
  'id': id,
  'code': 'DH$id',
  'district': 'Quận 3',
  'address': '$id Lê Lợi',
  'ceremonyDate': '2026-11-15',
});

void main() {
  test('tuyến cùng ngày chưa có đơn thì đi từ công ty', () {
    final origin = originForPending(routeStops: [], companyName: 'Công ty Mẫu', companyAddress: '1 Nguyễn Huệ');
    expect(origin.label, 'Công ty Mẫu');
    expect(origin.address, '1 Nguyễn Huệ');
  });

  test('có đơn trên tuyến thì đi từ đơn cuối', () {
    final origin = originForPending(
      routeStops: [order('000001'), order('000002')],
      companyName: 'Công ty Mẫu',
      companyAddress: '1 Nguyễn Huệ',
    );
    expect(origin.label, 'DH000002');
    expect(origin.address, '000002 Lê Lợi, Quận 3, TP. Hồ Chí Minh');
  });

  test('chưa có địa chỉ công ty thì không có điểm đi', () {
    final origin = originForPending(routeStops: [], companyName: '', companyAddress: ' ');
    expect(origin.label, 'vị trí hiện tại');
    expect(origin.address, isNull);
  });
}
