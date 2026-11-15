import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';

/// Đơn của nhân viên có so sánh hàng hóa, đúng như specs/013-company-info/contracts/api.md.
Map<String, dynamic> orderJson({Object? itemDiff = _diff, List<Object>? items}) => {
  'id': 'o1',
  'code': 'DH000145',
  'status': 'ASSIGNED',
  'customerName': 'Khách Demo Hà',
  'phones': ['0900000201'],
  'district': 'Quận 3',
  'address': '12 Đường Mẫu H',
  'ceremonyDate': '2026-11-20',
  'ceremonyTime': '16:00',
  'packageName': 'Gói 1',
  'templateName': 'Cúng xe mới',
  'packageId': 'p1',
  'templateId': 't1',
  'items':
      items ??
      [
        {
          'name': 'Trái cây',
          'unit': 'mâm',
          'quantity': 2,
          'note': 'có thanh long',
          'change': 'CHANGED',
          'fromQuantity': 1,
          'fromUnit': 'mâm',
        },
        {'name': 'Nhang đèn', 'unit': 'bộ', 'quantity': 1, 'note': '', 'change': null},
        {'name': 'Xôi gấc', 'unit': 'đĩa', 'quantity': 1, 'note': '', 'change': 'ADDED'},
      ],
  'itemDiff': itemDiff,
  'priceVnd': 1000000,
  'depositVnd': 0,
  'dueVnd': 1000000,
  'gifts': '',
  'note': '',
  'failedContactCount': 0,
  'contacts': <Object>[],
};

const _diff = {
  'standardPackageName': 'Gói 1',
  'standardPriceVnd': 1000000,
  'standardItems': [
    {'name': 'Trái cây', 'unit': 'mâm', 'quantity': 1, 'note': ''},
    {'name': 'Hoa cúng', 'unit': 'bình', 'quantity': 1, 'note': ''},
    {'name': 'Nhang đèn', 'unit': 'bộ', 'quantity': 1, 'note': ''},
  ],
  'removedItems': [
    {'name': 'Hoa cúng', 'unit': 'bình', 'quantity': 1, 'note': ''},
  ],
  'added': 1,
  'removed': 1,
  'changed': 1,
  'matchesStandard': false,
};

void main() {
  test('đọc id gói và mẫu để mở nhanh từ chi tiết đơn; đơn không gắn thì null', () {
    final order = CourierOrder.fromJson(orderJson());
    expect(order.packageId, 'p1');
    expect(order.templateId, 't1');
    final bare = CourierOrder.fromJson({...orderJson(), 'packageId': null, 'templateId': null});
    expect(bare.packageId, isNull);
    expect(bare.templateId, isNull);
  });

  test('đọc nhãn từng món và itemDiff từ JSON thật', () {
    final order = CourierOrder.fromJson(orderJson());
    expect(order.items[0]['change'], 'CHANGED');
    expect(order.items[0]['fromQuantity'], 1);
    final diff = order.itemDiff!;
    expect(diff.standardPackageName, 'Gói 1');
    expect(diff.standardPriceVnd, 1000000);
    expect(diff.standardItems.map((item) => item.name), ['Trái cây', 'Hoa cúng', 'Nhang đèn']);
    expect(diff.removedItems.single.name, 'Hoa cúng');
    expect(diff.summary, 'Gói 1 · thêm 1, bớt 1, đổi 1');
  });

  test('đúng chuẩn ghi "Đúng chuẩn <gói> · N món"', () {
    final order = CourierOrder.fromJson(
      orderJson(
        itemDiff: {
          ..._diff,
          'removedItems': <Object>[],
          'added': 0,
          'removed': 0,
          'changed': 0,
          'matchesStandard': true,
        },
      ),
    );
    expect(order.itemDiff!.summary, 'Đúng chuẩn Gói 1 · 3 món');
  });

  test('itemDiff null hoặc thiếu (đơn cũ, bản lưu cũ) không lỗi', () {
    expect(CourierOrder.fromJson(orderJson(itemDiff: null)).itemDiff, isNull);
    expect(CourierOrder.fromJson(orderJson()..remove('itemDiff')).itemDiff, isNull);
  });
}
