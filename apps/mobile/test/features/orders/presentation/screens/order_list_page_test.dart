import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/data/models/order_model.dart';
import 'package:so_giao_hang/features/orders/presentation/controllers/delivery_viewmodel.dart';
import 'package:so_giao_hang/features/orders/presentation/screens/order_list_page.dart';

import '../../../../support/test_app.dart';

class _BrokenViewModel extends DeliveryViewModel {
  bool broken = true;

  @override
  Future<void> loadOrders() async {
    if (broken) {
      setError('Không thể tải đơn hàng');
    } else {
      await super.loadOrders();
    }
  }
}

void main() {
  useTestDatabase();

  final start = find.byKey(const Key('shift-start'));
  final end = find.byKey(const Key('shift-end'));

  testWidgets('hiện số đếm, ngày và đủ thông tin trên thẻ', (tester) async {
    await addOrder(tester, 'a', status: OrderModel.statusDelivered);
    await addOrder(tester, 'b', status: OrderModel.statusConfirmed);
    await addOrder(tester, 'c');
    await pumpScreen(tester, const OrderListPage());

    expect(find.byKey(const Key('order-card')), findsNWidgets(3));
    expect(find.byKey(const Key('stat-done')), findsOneWidget);
    final date = today;
    final label = '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    expect(find.textContaining(label), findsOneWidget);
    expect(find.text('Khách c'), findsOneWidget);
    expect(find.text('Gói c'), findsOneWidget);
    expect(find.text('Địa chỉ c'), findsOneWidget);
    expect(find.textContaining('9:00 A.M'), findsNWidgets(3));
  });

  testWidgets('mỗi trạng thái có nhãn chữ', (tester) async {
    await addOrder(tester, 'a', status: OrderModel.statusDelivered);
    await addOrder(tester, 'b', status: OrderModel.statusConfirmed);
    await addOrder(tester, 'c');
    await addOrder(tester, 'd', status: OrderModel.statusCancelled);
    await pumpScreen(tester, const OrderListPage(), size: const Size(390, 1400));

    for (final label in ['Đã Giao', 'Đang Giao', 'Chờ Giao', 'Đã Hủy']) {
      expect(find.descendant(of: find.byKey(const Key('order-status')), matching: find.text(label)), findsOneWidget);
    }
  });

  testWidgets('đơn nhập tay hiện đúng tên trong đơn', (tester) async {
    await addOrder(tester, 'a', name: 'Chị Nhập Tay');
    await pumpScreen(tester, const OrderListPage());
    expect(find.text('Chị Nhập Tay'), findsOneWidget);
  });

  testWidgets('bắt đầu ca chuyển đơn chờ sang đang giao', (tester) async {
    await addOrder(tester, 'a');
    await pumpScreen(tester, const OrderListPage());

    await tester.tap(start);
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Bắt đầu'));
    await settle(tester);

    expect(find.text('Đang Giao'), findsWidgets);
    expect(start, findsNothing);
    expect(end, findsOneWidget);
  });

  testWidgets('kết thúc khi còn đơn đang giao thì giải thích cách làm', (tester) async {
    await addOrder(tester, 'a', status: OrderModel.statusConfirmed);
    await pumpScreen(tester, const OrderListPage());

    await tester.tap(end);
    await settle(tester);

    expect(find.text('Chưa thể kết thúc'), findsOneWidget);
    expect(find.textContaining('Còn 1 đơn đang giao'), findsOneWidget);
  });

  testWidgets('ngày không có đơn hiện trạng thái trống có nút thêm', (tester) async {
    await pumpScreen(tester, const OrderListPage());
    expect(find.text('Chưa có đơn hàng'), findsOneWidget);
    expect(find.text('Thêm đơn đầu tiên'), findsOneWidget);
    expect(start, findsNothing);
  });

  testWidgets('tải lỗi thì có lời báo và thử lại được', (tester) async {
    final viewModel = _BrokenViewModel();
    await addOrder(tester, 'a');
    await pumpScreen(tester, const OrderListPage(), delivery: viewModel);
    expect(find.text('Không thể tải đơn hàng'), findsOneWidget);

    viewModel.broken = false;
    await tester.tap(find.text('Thử lại'));
    await settle(tester);
    expect(find.byKey(const Key('order-card')), findsOneWidget);
  });
}
