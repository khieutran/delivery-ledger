import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/data/models/order_model.dart';
import 'package:so_giao_hang/features/income/presentation/screens/income_page.dart';
import 'package:so_giao_hang/features/orders/presentation/controllers/delivery_viewmodel.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../support/test_app.dart';

void main() {
  useTestDatabase();

  final total = find.byKey(const Key('income-total'));

  Future<void> completeTwoOrders(WidgetTester tester) async {
    final first = await addOrder(tester, 'a', status: OrderModel.statusConfirmed);
    final second = await addOrder(tester, 'b', status: OrderModel.statusConfirmed);
    final viewModel = DeliveryViewModel();
    await viewModel.completeDelivery(order: first, distanceKm: 20, tip: 10000);
    await viewModel.completeDelivery(order: second, distanceKm: 5);
  }

  Finder day(int number) {
    final matches = find.descendant(of: find.byType(TableCalendar<void>), matching: find.text('$number'));
    return number < 15 ? matches.first : matches.last;
  }

  testWidgets('hiện tổng tháng và từng khoản', (tester) async {
    await completeTwoOrders(tester);
    await pumpScreen(tester, const IncomePage(), size: const Size(390, 1400));

    expect(find.descendant(of: total, matching: find.text('255.000đ')), findsOneWidget);
    expect(find.text('Ngày làm'), findsOneWidget);
    expect(find.text('Đơn hàng'), findsOneWidget);
    expect(find.text('220.000đ'), findsOneWidget);
    expect(find.text('25.000đ'), findsOneWidget);
    expect(find.text('10.000đ'), findsOneWidget);
  });

  testWidgets('đổi tháng thì số liệu đổi theo', (tester) async {
    await completeTwoOrders(tester);
    await pumpScreen(tester, const IncomePage(), size: const Size(390, 1400));
    if (today.month == 1) return;

    final previous = find.byKey(Key('month-${today.month - 1}'));
    await tester.ensureVisible(previous);
    await tester.tap(previous);
    await settle(tester);

    expect(find.descendant(of: total, matching: find.text('0đ')), findsOneWidget);
  });

  testWidgets('tháng chưa tới không chọn được', (tester) async {
    await pumpScreen(tester, const IncomePage(), size: const Size(390, 1400));
    if (today.month == 12) return;

    final next = find.byKey(Key('month-${today.month + 1}'));
    await tester.ensureVisible(next);
    await tester.tap(next, warnIfMissed: false);
    await settle(tester);

    final selected = tester.widget<Semantics>(
      find.descendant(of: find.byKey(Key('month-${today.month}')), matching: find.byType(Semantics)).first,
    );
    expect(selected.properties.selected, isTrue);
  });

  testWidgets('chọn ngày có đơn thì thấy từng đơn và tổng ngày', (tester) async {
    await completeTwoOrders(tester);
    await pumpScreen(tester, const IncomePage(), size: const Size(390, 1600));

    await tester.ensureVisible(day(today.day));
    await tester.tap(day(today.day));
    await settle(tester);

    expect(find.text('Khách a'), findsOneWidget);
    expect(find.text('Khách b'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('day-total')), matching: find.text('255.000đ')), findsOneWidget);
  });

  testWidgets('chọn ngày không có đơn thì có lời báo', (tester) async {
    await pumpScreen(tester, const IncomePage(), size: const Size(390, 1600));
    final empty = today.day == 15 ? 16 : 15;

    await tester.ensureVisible(day(empty));
    await tester.tap(day(empty));
    await settle(tester);

    expect(find.text('Không có đơn giao trong ngày này'), findsOneWidget);
  });
}
