import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/data/route_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/upcoming_routes.dart';

CourierRoute route(String status, {List<String> reasons = const []}) => CourierRoute.fromJson({
  'status': status,
  'confirmedAt': status == 'CONFIRMED' ? '2026-11-11T13:05:00.000Z' : null,
  'reasons': reasons,
  'stops': <Map<String, dynamic>>[],
});

void main() {
  final today = DateTime(2026, 11, 11);
  late List<String> events;
  late ConfirmOutcome outcome;

  setUp(() {
    events = [];
    outcome = ConfirmOutcome.confirmed;
  });

  Future<void> show(WidgetTester tester, List<UpcomingDay> days, {int tomorrowPending = 0}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpcomingRoutes(
            today: today,
            days: days,
            tomorrowPending: tomorrowPending,
            onOpen: (day) => events.add('open ${day.day}/${day.month}'),
            onConfirm: (day) async {
              events.add('confirm ${day.day}/${day.month}');
              return outcome;
            },
          ),
        ),
      ),
    );
  }

  testWidgets('ngày mai chưa chốt: ô lớn ghi ngày, số đơn, Chưa chốt, có Chốt tuyến và Xem tuyến', (tester) async {
    await show(tester, [UpcomingDay(DateTime(2026, 11, 12), 3, route('UNCONFIRMED'))]);
    final box = find.byKey(const Key('upcoming-tomorrow'));
    expect(find.descendant(of: box, matching: find.text('Tuyến ngày mai 12/11')), findsOneWidget);
    expect(find.descendant(of: box, matching: find.text('3 đơn đã liên hệ · Chưa chốt')), findsOneWidget);
    await tester.tap(find.byKey(const Key('route-confirm')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('route-open-2026-11-12')));
    expect(events, ['confirm 12/11', 'open 12/11']);
    expect(find.text('Đã chốt tuyến ngày 12/11.'), findsOneWidget);
  });

  testWidgets('đã chốt: ghi giờ chốt, không còn nút Chốt tuyến', (tester) async {
    await show(tester, [UpcomingDay(DateTime(2026, 11, 12), 3, route('CONFIRMED'))]);
    expect(find.text('3 đơn đã liên hệ · ✓ Đã chốt 20:05'), findsOneWidget);
    expect(find.byKey(const Key('route-confirm')), findsNothing);
    expect(find.byKey(const Key('route-open-2026-11-12')), findsOneWidget);
  });

  testWidgets('cần chốt lại kèm lý do; mất mạng khi chốt thì báo cần mạng', (tester) async {
    outcome = ConfirmOutcome.offline;
    await show(tester, [
      UpcomingDay(DateTime(2026, 11, 12), 4, route('NEEDS_RECONFIRM', reasons: ['Có 1 đơn mới'])),
    ]);
    expect(find.text('4 đơn đã liên hệ · Cần chốt lại: Có 1 đơn mới'), findsOneWidget);
    await tester.tap(find.byKey(const Key('route-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Cần có mạng để chốt tuyến. Thử lại khi có mạng.'), findsOneWidget);
  });

  testWidgets('các ngày sau ngày mai là dòng gọn, bấm mở Xem tuyến; không có đơn ngày mai thì không có ô lớn', (tester) async {
    await show(tester, [
      UpcomingDay(DateTime(2026, 11, 13), 2, route('UNCONFIRMED')),
      UpcomingDay(DateTime(2026, 11, 15), 1, null),
    ]);
    expect(find.byKey(const Key('upcoming-tomorrow')), findsNothing);
    expect(find.text('13/11 · 2 đơn · Chưa chốt'), findsOneWidget);
    expect(find.text('15/11 · 1 đơn · Chưa tải được tuyến'), findsOneWidget);
    await tester.tap(find.byKey(const Key('upcoming-2026-11-15')));
    expect(events, ['open 15/11']);
  });

  testWidgets('ngày mai chưa có đơn: một dòng báo rõ thay cho ô lớn', (tester) async {
    await show(tester, []);
    final empty = find.byKey(const Key('upcoming-tomorrow-empty'));
    expect(find.descendant(of: empty, matching: find.text('Ngày mai 12/11 chưa có đơn')), findsOneWidget);
    expect(find.byKey(const Key('upcoming-tomorrow')), findsNothing);
  });

  testWidgets('ngày mai còn đơn chưa gọi: dòng báo nhắc gọi xong mới chốt được', (tester) async {
    await show(tester, [UpcomingDay(DateTime(2026, 11, 13), 2, route('UNCONFIRMED'))], tomorrowPending: 2);
    expect(find.text('Ngày mai 12/11 còn 2 đơn chờ liên hệ, gọi xong mới chốt được tuyến'), findsOneWidget);
    expect(find.text('13/11 · 2 đơn · Chưa chốt'), findsOneWidget);
  });
}
