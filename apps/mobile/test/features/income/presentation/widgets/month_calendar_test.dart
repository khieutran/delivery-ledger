import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/income/data/income_models.dart';
import 'package:so_giao_hang/features/income/presentation/widgets/month_calendar.dart';

void main() {
  final opened = <DateTime>[];

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MonthCalendar(
            month: DateTime(2026, 11),
            today: DateTime(2026, 11, 13),
            days: const {'2026-11-11': IncomeDayStatus.closed, '2026-11-13': IncomeDayStatus.pending},
            onOpenDay: opened.add,
          ),
        ),
      ),
    );
  }

  setUp(opened.clear);

  testWidgets('tuần bắt đầu thứ Hai; tháng 11/2026 bắt đầu bằng ngày mờ 26/10', (tester) async {
    await show(tester);
    final headers = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
    final xs = [for (final h in headers) tester.getCenter(find.text(h)).dx];
    expect(xs, orderedEquals([...xs]..sort()));
    expect(find.byKey(const Key('cal-out-2026-10-26')), findsOneWidget);
    expect(find.byKey(const Key('cal-day-2026-11-01')), findsOneWidget);
    expect(tester.getCenter(find.byKey(const Key('cal-day-2026-11-01'))).dx, closeTo(xs.last, 1));
  });

  testWidgets('ngày đã chốt ca tô tròn đặc, ngày chờ chốt ca viền nét đứt, hôm nay có vòng', (tester) async {
    await show(tester);
    expect(find.byKey(const Key('cal-closed-2026-11-11')), findsOneWidget);
    expect(find.byKey(const Key('cal-pending-2026-11-13')), findsOneWidget);
    expect(find.byKey(const Key('cal-today')), findsOneWidget);
    expect(find.text('Đã chốt ca'), findsOneWidget);
    expect(find.text('Chờ chốt ca'), findsOneWidget);
    expect(find.text('Hôm nay'), findsOneWidget);
  });

  testWidgets('bấm ngày có đơn thì mở ngày đó; ngày không đi làm không bấm được; ô bấm ≥ 44 điểm', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('cal-day-2026-11-11')));
    await tester.tap(find.byKey(const Key('cal-day-2026-11-13')));
    await tester.tap(find.byKey(const Key('cal-day-2026-11-12')));
    expect(opened, [DateTime(2026, 11, 11), DateTime(2026, 11, 13)]);
    expect(tester.getSize(find.byKey(const Key('cal-day-2026-11-11'))).height, greaterThanOrEqualTo(44));
  });
}
