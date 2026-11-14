import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/orders/data/order_models.dart';

/// Phần hàng hóa của `GET /orders/:id` đúng như specs/013-company-info/contracts/api.md.
Map<String, dynamic> detail({bool withDiff = true}) => {
  'id': 'o1',
  'code': 'DH000145',
  'customerName': 'Khách Demo Hà',
  'phones': ['0900000201'],
  'district': 'Quận 3',
  'address': '12 Đường Mẫu H',
  'ceremonyDate': '2026-11-20',
  'ceremonyTime': '16:00',
  'packageName': 'Gói 1',
  'priceVnd': 1000000,
  'templateName': 'Cúng xe mới',
  'depositVnd': 0,
  'note': '',
  'status': 'NEW',
  'items': [
    {
      'name': 'Trái cây',
      'unit': 'mâm',
      'quantity': 2,
      'note': '',
      'change': 'CHANGED',
      'fromQuantity': 1,
      'fromUnit': 'mâm',
    },
    {'name': 'Xôi gấc', 'unit': 'đĩa', 'quantity': 1, 'note': '', 'change': 'ADDED'},
    {'name': 'Nhang đèn', 'unit': 'bộ', 'quantity': 1, 'note': '', 'change': null},
  ],
  'itemDiff': withDiff
      ? {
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
        }
      : null,
};

void main() {
  test('đọc nhãn thêm, đổi và itemDiff từ JSON thật', () {
    final order = OrderSummary.fromJson(detail());
    expect(order.items[0].change, ItemChange.changed);
    expect(order.items[0].fromQuantity, 1);
    expect(order.items[0].fromUnit, 'mâm');
    expect(order.items[1].change, ItemChange.added);
    expect(order.items[2].change, isNull);
    final diff = order.itemDiff!;
    expect(diff.standardPackageName, 'Gói 1');
    expect(diff.standardPriceVnd, 1000000);
    expect(diff.standardItems.map((item) => item.name), ['Trái cây', 'Hoa cúng', 'Nhang đèn']);
    expect(diff.removedItems.single.name, 'Hoa cúng');
    expect((diff.added, diff.removed, diff.changed, diff.matchesStandard), (1, 1, 1, false));
  });

  test('itemDiff null hoặc thiếu (danh sách) không lỗi', () {
    expect(OrderSummary.fromJson(detail(withDiff: false)).itemDiff, isNull);
    final listRow = detail()..remove('itemDiff');
    expect(OrderSummary.fromJson(listRow).itemDiff, isNull);
  });
}
