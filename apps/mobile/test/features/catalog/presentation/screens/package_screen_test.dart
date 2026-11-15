import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_models.dart';
import 'package:so_giao_hang/features/catalog/presentation/screens/package_screen.dart';

import '../../../../support/test_app.dart';

const _items = [
  PackageItemInfo(name: 'Trái cây', unit: 'mâm', quantity: 1, note: '5 loại theo mùa'),
  PackageItemInfo(name: 'Hoa cúng', unit: 'bình', quantity: 1),
];

void main() {
  testWidgets('tên, giá, số món chuẩn và khung hàng chuẩn', (tester) async {
    await pumpScreen(tester, const PackageScreen(name: 'Gói 1', priceVnd: 1000000, items: _items));
    expect(find.text('Gói 1'), findsOneWidget);
    expect(find.text('1.000.000đ · 2 món chuẩn'), findsOneWidget);
    final box = find.byKey(const Key('package-items'));
    expect(find.descendant(of: box, matching: find.text('Trái cây')), findsOneWidget);
    expect(find.descendant(of: box, matching: find.text('1 mâm')), findsOneWidget);
    expect(find.descendant(of: box, matching: find.text('5 loại theo mùa')), findsOneWidget);
    expect(find.byKey(const Key('package-from-order')), findsNothing);
  });

  testWidgets('mở từ đơn ghi "Hàng chuẩn lúc tạo đơn"; 320 điểm chữ 1,5 lần không tràn', (tester) async {
    await pumpScreen(
      tester,
      const PackageScreen(name: 'Gói Đầy tháng cao cấp', priceVnd: 3290000, items: _items, fromOrder: true),
      size: const Size(320, 640),
      textScale: 1.5,
    );
    expect(find.text('Hàng chuẩn lúc tạo đơn'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
