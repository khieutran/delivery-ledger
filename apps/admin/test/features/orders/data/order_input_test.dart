import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang_admin/features/orders/data/order_input.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  const catalog = CatalogSnapshot(
    packages: [
      CatalogPackage(
        id: 'p1',
        name: 'Gói 1',
        priceVnd: 1000000,
        isActive: true,
        items: [
          CatalogItem(name: 'Trái cây', unit: 'mâm', quantity: 1),
          CatalogItem(name: 'Nhang đèn', unit: 'bộ', quantity: 1),
        ],
      ),
    ],
    templates: [CatalogTemplate(id: 't1', name: 'Cúng xe mới', isActive: true)],
  );

  OrderDraft draft({String? packageName}) => OrderDraft(
    customerName: 'chị Lan',
    phones: const ['0900000101'],
    district: 'Quận 1',
    address: '12 Đường Mẫu',
    templateName: 'Cúng xe mới',
    orderDate: null,
    ceremonyDate: DateTime(2030, 11, 8),
    ceremonyTime: '09:00',
    packageName: packageName,
    priceVnd: 1000000,
    depositVnd: 0,
    note: '',
    staffLabel: '',
  );

  test('hàng hóa lấy từ hàng chuẩn của gói có tên trong file (specs/013 FR-002)', () {
    final input = draftToInput(draft(packageName: 'gói 1'), catalog, source: 'EXCEL');
    expect(input['packageId'], 'p1');
    expect(input['templateId'], 't1');
    expect(input['items'], [
      {'name': 'Trái cây', 'unit': 'mâm', 'quantity': 1, 'note': ''},
      {'name': 'Nhang đèn', 'unit': 'bộ', 'quantity': 1, 'note': ''},
    ]);
  });

  test('gói không có trong danh mục thì không có hàng hóa', () {
    final input = draftToInput(draft(packageName: 'Gói Lạ'), catalog, source: 'EXCEL');
    expect(input['packageId'], isNull);
    expect(input['items'], isEmpty);
  });
}
