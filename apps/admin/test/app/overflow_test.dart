import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/catalog/presentation/screens/catalog_page.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/screens/import_page.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/screens/order_form_page.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/screens/orders_page.dart';

import '../support/fake_catalog.dart';
import '../support/fake_orders.dart';

void main() {
  final sample = File('../../specs/005-order-intake/don-hang-mau.xlsx').readAsBytesSync();

  for (final (name, size) in [('1280x800', Size(1280, 800)), ('1024x768', Size(1024, 768))]) {
    group('$name với chữ 1,5 lần', () {
      Future<void> check(WidgetTester tester, Widget page, {Future<void> Function()? after}) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)),
                child: Scaffold(body: page),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await after?.call();
        expect(tester.takeException(), isNull);
      }

      testWidgets('danh sách đơn', (tester) {
        return check(
          tester,
          OrdersPage(
            repository: FakeOrders(),
            assignment: FakeAssignment(),
            onImport: () {},
            onCreate: () {},
            onOpen: (_) {},
          ),
        );
      });
      testWidgets('bảng giá', (tester) => check(tester, CatalogPage(repository: FakeCatalogRepository())));
      testWidgets('tạo đơn', (tester) {
        return check(tester, OrderFormPage(orders: FakeOrders(), catalog: FakeCatalogRepository()));
      });
      testWidgets('xem trước nhập Excel', (tester) {
        return check(
          tester,
          ImportPage(
            orders: FakeOrders(),
            catalog: FakeCatalogRepository(),
            pickFile: () async => (name: 'don-hang-mau.xlsx', bytes: sample),
            today: DateTime(2026, 11, 7),
          ),
          after: () async {
            await tester.tap(find.byKey(const Key('import-pick')));
            await tester.pumpAndSettle();
          },
        );
      });
    });
  }
}
