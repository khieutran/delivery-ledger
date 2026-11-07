import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/data/models/order_model.dart';
import 'package:so_giao_hang/data/repositories/delivery_repository.dart';
import 'package:so_giao_hang/features/orders/presentation/controllers/delivery_viewmodel.dart';
import 'package:so_giao_hang/features/orders/presentation/screens/order_detail_page.dart';
import 'package:so_giao_hang/features/orders/presentation/screens/order_list_page.dart';

import '../../../../support/test_app.dart';

void main() {
  useTestDatabase();

  final km = find.byKey(const Key('order-km'));
  final tip = find.byKey(const Key('order-tip'));
  final total = find.byKey(const Key('order-total'));
  final complete = find.byKey(const Key('order-complete'));
  final edit = find.byKey(const Key('order-edit'));

  Future<void> openFromList(WidgetTester tester) async {
    await pumpScreen(tester, const OrderListPage(), size: const Size(390, 1200));
    await tester.tap(find.byKey(const Key('order-card')));
    await settle(tester);
  }

  testWidgets('hiện đủ thông tin đơn, ghi chú và ba ô ảnh', (tester) async {
    await addOrder(tester, 'a', status: OrderModel.statusConfirmed, note: 'Gọi trước khi tới');
    await openFromList(tester);

    expect(find.text('Khách a'), findsOneWidget);
    expect(find.text('0900000009'), findsOneWidget);
    expect(find.text('Địa chỉ a'), findsOneWidget);
    expect(find.text('Gói a'), findsOneWidget);
    expect(find.text('9:00 A.M'), findsOneWidget);
    expect(find.text('Gọi trước khi tới'), findsOneWidget);
    expect(find.text('Đang Giao'), findsOneWidget);
    for (final label in ['Trước', 'Giữa', 'Sau']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('từ danh sách tới gọi khách trong hai lần chạm', (tester) async {
    await addOrder(tester, 'a');
    await openFromList(tester);
    expect(find.byKey(const Key('order-phone')).hitTestable(), findsOneWidget);
  });

  testWidgets('bấm số điện thoại thì gọi đúng số', (tester) async {
    final order = await addOrder(tester, 'a');
    String? dialed;
    await pumpScreen(
      tester,
      OrderDetailPage(order: order, customerName: 'Khách a', dial: (number) async => dialed = number),
    );
    await tester.tap(find.byKey(const Key('order-phone')));
    expect(dialed, '0900000009');
  });

  testWidgets('nhập km và tip thì tổng cập nhật đúng quy tắc tính tiền', (tester) async {
    await addOrder(tester, 'a', status: OrderModel.statusConfirmed);
    await openFromList(tester);

    await tester.enterText(km, '20');
    await tester.enterText(tip, '50000');
    await tester.pump();

    expect(find.descendant(of: total, matching: find.text('195.000đ')), findsOneWidget);
  });

  testWidgets('km dùng dấu phẩy vẫn tính đúng', (tester) async {
    await addOrder(tester, 'a', status: OrderModel.statusConfirmed);
    await openFromList(tester);

    await tester.enterText(km, '16,5');
    await tester.pump();

    expect(find.descendant(of: total, matching: find.text('127.500đ')), findsOneWidget);
  });

  testWidgets('chưa nhập km thì báo lỗi cạnh ô km và không lưu', (tester) async {
    await addOrder(tester, 'a', status: OrderModel.statusConfirmed);
    await openFromList(tester);

    await tester.ensureVisible(complete);
    await tester.tap(complete);
    await settle(tester);

    expect(find.text('Vui lòng nhập số km'), findsOneWidget);
    expect(find.text('Hoàn thành đơn?'), findsNothing);
    expect(await DeliveryRepository().getDeliveryByOrderId('a'), isNull);
  });

  testWidgets('hoàn thành đơn lưu thu nhập và quay về danh sách', (tester) async {
    await addOrder(tester, 'a', status: OrderModel.statusConfirmed);
    await openFromList(tester);

    await tester.enterText(km, '20');
    await tester.pump();
    await tester.tap(complete);
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Xác nhận'));
    await settle(tester);

    expect(find.byKey(const Key('order-card')), findsOneWidget);
    expect(find.text('Đã Giao'), findsOneWidget);
    expect((await DeliveryRepository().getDeliveryByOrderId('a'))!.totalIncome, 145000);
  });

  testWidgets('đơn đã giao chỉ đọc, hiện đúng số đã lưu', (tester) async {
    final order = await addOrder(tester, 'a', status: OrderModel.statusConfirmed);
    final viewModel = DeliveryViewModel();
    await viewModel.completeDelivery(order: order, distanceKm: 20, tip: 50000);
    await pumpScreen(tester, const OrderListPage(), delivery: viewModel, size: const Size(390, 1200));
    await tester.tap(find.byKey(const Key('order-card')));
    await settle(tester);

    expect(km, findsNothing);
    expect(complete, findsNothing);
    expect(edit, findsNothing);
    expect(find.descendant(of: total, matching: find.text('195.000đ')), findsOneWidget);
  });

  testWidgets('đơn đã hủy không hoàn thành và không sửa được', (tester) async {
    await addOrder(tester, 'a', status: OrderModel.statusCancelled);
    await openFromList(tester);
    expect(complete, findsNothing);
    expect(edit, findsNothing);
  });

  testWidgets('sửa đơn chưa giao thì chi tiết cập nhật theo', (tester) async {
    await addOrder(tester, 'a');
    await openFromList(tester);

    await tester.tap(edit);
    await settle(tester);
    await tester.enterText(find.byKey(const Key('form-address')), 'Địa chỉ mới');
    await tester.tap(find.byKey(const Key('edit-save')));
    await settle(tester);

    expect(find.text('Địa chỉ mới'), findsOneWidget);
    expect(db.ordersBox.get('a')!.ceremonyAddress, 'Địa chỉ mới');
    expect(db.ordersBox.get('a')!.snapshotCustomerName, 'Khách a');
  });
}
