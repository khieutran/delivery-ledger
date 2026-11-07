import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/data/models/order_model.dart';
import 'package:so_giao_hang/features/income/presentation/screens/income_page.dart';
import 'package:so_giao_hang/features/more/presentation/screens/more_page.dart';
import 'package:so_giao_hang/features/orders/presentation/screens/add_order_page.dart';
import 'package:so_giao_hang/features/orders/presentation/screens/edit_order_page.dart';
import 'package:so_giao_hang/features/orders/presentation/screens/order_detail_page.dart';
import 'package:so_giao_hang/features/orders/presentation/screens/order_list_page.dart';

import '../support/test_app.dart';

const _longName = 'Chị Nguyễn Thị Phương Thảo Có Tên Rất Dài Để Thử Tràn';
const _longText = 'Số 123 Đường Rất Dài Ở Phường Mẫu, Quận Mẫu, Thành Phố Mẫu, gần chợ, rẽ trái sau cây xăng';

void main() {
  useTestDatabase();

  for (final (name, size) in [('320 điểm', Size(320, 568)), ('390 điểm', Size(390, 844))]) {
    group('$name với chữ 1,5 lần', () {
      Future<void> check(WidgetTester tester, Widget Function(OrderModel order) build) async {
        final order = await addOrder(
          tester,
          'a',
          status: OrderModel.statusConfirmed,
          name: _longName,
          note: _longText,
          time: '10:30 A.M',
        );
        await pumpScreen(tester, build(order), size: size, textScale: 1.5);
        expect(tester.takeException(), isNull);
      }

      testWidgets('danh sách đơn', (tester) => check(tester, (_) => const OrderListPage()));
      testWidgets('chi tiết đơn', (tester) {
        return check(tester, (order) => OrderDetailPage(order: order, customerName: _longName));
      });
      testWidgets('sửa đơn', (tester) => check(tester, (order) => EditOrderPage(order: order)));
      testWidgets('thêm đơn', (tester) => check(tester, (_) => const AddOrderPage()));
      testWidgets('thu nhập', (tester) => check(tester, (_) => const IncomePage()));
      testWidgets('tab Khác', (tester) async {
        final session = await testSession();
        await check(tester, (_) => MorePage(controller: session, onCheckConnection: () {}));
      });
    });
  }
}
