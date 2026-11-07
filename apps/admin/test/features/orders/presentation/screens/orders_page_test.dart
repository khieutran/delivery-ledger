import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/screens/orders_page.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/widgets/order_labels.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../support/fake_orders.dart';

void main() {
  late FakeOrders orders;

  Future<void> show(WidgetTester tester, {Size size = const Size(1280, 900), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: OrdersPage(repository: orders, onImport: () {}, onCreate: () {}, onOpen: (_) {}),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() => orders = FakeOrders());

  testWidgets('hiện từng đơn với mã, khách, quận, ngày giờ, giá và trạng thái', (tester) async {
    await show(tester);
    expect(find.text('DH000001'), findsOneWidget);
    expect(find.text('chị Lan'), findsOneWidget);
    expect(find.text('08/11/2026 09:00'), findsWidgets);
    expect(find.text('1.990.000đ'), findsOneWidget);
    expect(find.widgetWithText(OrderStatusChip, 'Hủy'), findsOneWidget);
    expect(find.widgetWithText(OrderStatusChip, 'Mới'), findsNWidgets(2));
    expect(find.text('3 đơn'), findsOneWidget);
  });

  testWidgets('chip quận có số đơn, bấm thì lọc theo quận', (tester) async {
    await show(tester);
    expect(find.text('Thủ Đức 2', findRichText: true), findsOneWidget);
    await tester.tap(find.text('Thủ Đức 2', findRichText: true));
    await tester.pumpAndSettle();
    expect(orders.filters.last.districts, {'Thủ Đức'});
    expect(find.text('chị Lan'), findsNothing);
    expect(find.text('anh Minh'), findsOneWidget);
  });

  testWidgets('lọc trạng thái và tìm kiếm gửi đúng bộ lọc', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('status-CANCELLED')));
    await tester.pumpAndSettle();
    expect(orders.filters.last.status, 'CANCELLED');
    await tester.enterText(find.byKey(const Key('orders-search')), 'DH000002');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(orders.filters.last.query, 'DH000002');
  });

  testWidgets('chọn nhiều đơn thấy số đơn và tổng giá', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('select-o1')));
    await tester.tap(find.byKey(const Key('select-o2')));
    await tester.pump();
    expect(find.text('Đã chọn 2 đơn'), findsOneWidget);
    expect(find.text('Tổng 2.989.000đ'), findsOneWidget);
    await tester.tap(find.byKey(const Key('select-all')));
    await tester.pump();
    expect(find.text('Đã chọn 3 đơn'), findsOneWidget);
  });

  testWidgets('bấm Bỏ chọn thì thanh đơn đang chọn biến mất', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('select-o1')));
    await tester.pump();
    expect(find.byKey(const Key('selection-bar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('clear-selection')));
    await tester.pump();
    expect(find.byKey(const Key('selection-bar')), findsNothing);
    final box = tester.widget<Checkbox>(find.byKey(const Key('select-o1')));
    expect(box.value, isFalse);
  });

  testWidgets('dưới ngày cúng có ngày âm lịch', (tester) async {
    await show(tester);
    expect(find.text('30/9 âm'), findsWidgets);
  });

  testWidgets('không có đơn thì có trạng thái trống', (tester) async {
    orders.orders = [];
    await show(tester);
    expect(find.text('Chưa có đơn nào'), findsOneWidget);
  });

  testWidgets('tải lỗi thì báo và thử lại được', (tester) async {
    orders.failure = const ApiException('NETWORK', 'Mất mạng', 0);
    await show(tester);
    expect(find.text('Mất mạng'), findsOneWidget);
    orders.failure = null;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('chị Lan'), findsOneWidget);
  });

  testWidgets('màn hẹp và chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(390, 844), textScale: 1.5);
    expect(tester.takeException(), isNull);
    expect(find.text('chị Lan'), findsOneWidget);
  });
}
