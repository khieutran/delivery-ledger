import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/income/data/income_cache.dart';
import 'package:so_giao_hang/features/income/data/income_repository.dart';
import 'package:so_giao_hang/features/income/presentation/controllers/income_controller.dart';
import 'package:so_giao_hang/features/income/presentation/screens/income_screen.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Máy chủ giả trả JSON như `GET /me/income/month` (specs/012 contracts/api.md).
class MonthApi implements IncomeRepository {
  final months = <String>[];
  final byMonth = <String, Map<String, dynamic>>{};

  @override
  ApiClient get api => throw UnimplementedError();
  @override
  String? Function() get token =>
      () => null;

  @override
  Future<Map<String, dynamic>> day(String day) async => {
    'day': day,
    'wageVnd': 0,
    'pending': false,
    'orders': [],
    'shifts': [],
  };

  @override
  Future<Map<String, dynamic>> month(String month) async {
    months.add(month);
    return byMonth[month] ?? {'month': month, 'days': [], 'shifts': []};
  }
}

void main() {
  late Box<dynamic> box;
  late MonthApi api;
  final clock = DateTime.utc(2026, 11, 13, 2);

  Future<IncomeController> show(WidgetTester tester, {Size size = const Size(390, 1400), double scale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = IncomeController(
      repository: api,
      cache: IncomeCache(box, now: () => clock),
      now: () => clock,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: Scaffold(body: IncomeScreen(controller: controller)),
        ),
      ),
    );
    await controller.refresh();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('income-month')));
    await tester.pumpAndSettle();
    return controller;
  }

  setUp(() async {
    box = await Hive.openBox<dynamic>('month_view_test', bytes: Uint8List(0));
    api = MonthApi();
    api.byMonth['2026-11'] = {
      'month': '2026-11',
      'wageVnd': 740000,
      'orderFeeVnd': 720000,
      'kmFeeVnd': 20000,
      'orderCount': 7,
      'dayCount': 2,
      'pending': {'orderCount': 2, 'wageVnd': 231000},
      'days': [
        {'day': '2026-11-11', 'status': 'CLOSED'},
        {'day': '2026-11-12', 'status': 'CLOSED'},
        {'day': '2026-11-13', 'status': 'PENDING'},
      ],
      'shifts': [
        {'id': 's2', 'closedAt': '2026-11-12T04:16:00.000Z', 'orderCount': 2, 'wageVnd': 220000, 'reconciled': false},
        {'id': 's1', 'closedAt': '2026-11-11T16:02:00.000Z', 'orderCount': 5, 'wageVnd': 520000, 'reconciled': true},
      ],
    };
  });
  tearDown(() => box.close());

  testWidgets('đầu màn Tổng tháng; thẻ số liệu; ô chờ chốt ca; không có tiền mặt, chuyển khoản, tip', (tester) async {
    await show(tester);
    expect(find.text('Tổng tháng 11'), findsOneWidget);
    expect(find.text('740.000đ'), findsWidgets);
    expect(find.byKey(const Key('pending-box')), findsOneWidget);
    expect(find.text('Chờ chốt ca: 2 đơn · công tạm 231.000đ'), findsOneWidget);
    expect(find.text('Chốt ca xong mới cộng vào tháng.'), findsOneWidget);
    for (final label in ['Ngày làm', 'Đơn hàng', 'Phí đơn', 'Phí km']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('720.000đ'), findsOneWidget);
    expect(find.text('20.000đ'), findsOneWidget);
    expect(find.textContaining('Tiền mặt'), findsNothing);
    expect(find.textContaining('Chuyển khoản'), findsNothing);
    expect(find.textContaining('tip'), findsNothing);
    expect(find.byKey(const Key('month-calendar')), findsOneWidget);
  });

  testWidgets('hàng chọn tháng 6 tháng gần nhất, tháng sau tắt; chọn tháng thì tải tháng đó', (tester) async {
    await show(tester);
    expect(find.byKey(const Key('month-6')), findsOneWidget);
    expect(find.byKey(const Key('month-11')), findsOneWidget);
    expect(find.byKey(const Key('month-12')), findsNothing);
    // Tháng hiện tại nằm trọn trong màn, không bị cắt ở mép phải.
    expect(tester.getRect(find.byKey(const Key('month-11'))).right, lessThanOrEqualTo(390));
    expect(
      tester.getCenter(find.byKey(const Key('month-11'))).dx,
      greaterThan(tester.getCenter(find.byKey(const Key('month-10'))).dx),
    );
    await tester.tap(find.byKey(const Key('month-10')));
    await tester.pumpAndSettle();
    expect(api.months.last, '2026-10');
    expect(find.text('Tổng tháng 10'), findsOneWidget);
    expect(find.text('Chưa chốt ca nào trong tháng'), findsOneWidget);
    expect(find.byKey(const Key('pending-box')), findsNothing);
  });

  testWidgets('chọn năm trước: tải tháng 12 năm đó, hàng chọn tháng là 6 tháng cuối năm đó', (tester) async {
    final controller = await show(tester);
    await tester.tap(find.byKey(const Key('income-year')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2025').last);
    await tester.pumpAndSettle();
    expect(api.months.last, '2025-12');
    expect(controller.selectedMonth, DateTime(2025, 12));
    expect(find.text('Tổng tháng 12'), findsOneWidget);
    for (var m = 7; m <= 12; m++) {
      expect(find.byKey(Key('month-$m')), findsOneWidget, reason: 'T$m');
    }
    await tester.tap(find.byKey(const Key('month-9')));
    await tester.pumpAndSettle();
    expect(api.months.last, '2025-09');
  });

  testWidgets(
    'ca đã chốt mới nhất trước kèm nhãn đối soát; bấm ca hoặc bấm ngày trên lịch thì mở tab Ngày của ngày đó',
    (tester) async {
      final controller = await show(tester);
      final newest = tester.getTopLeft(find.text('12/11 · 11:16 · 2 đơn')).dy;
      final older = tester.getTopLeft(find.text('11/11 · 23:02 · 5 đơn')).dy;
      expect(newest, lessThan(older));
      expect(find.text('Đã đối soát'), findsOneWidget);
      expect(find.text('Chờ đối soát'), findsOneWidget);
      await tester.tap(find.text('11/11 · 23:02 · 5 đơn'));
      await tester.pumpAndSettle();
      expect(controller.selectedDay, DateTime(2026, 11, 11));
      expect(find.byKey(const Key('income-prev')), findsOneWidget);

      await tester.tap(find.byKey(const Key('income-month')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('cal-day-2026-11-12')));
      await tester.tap(find.byKey(const Key('cal-day-2026-11-12')));
      await tester.pumpAndSettle();
      expect(controller.selectedDay, DateTime(2026, 11, 12));
    },
  );

  testWidgets('màn 320 điểm chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(320, 1400), scale: 1.5);
    expect(tester.takeException(), isNull);
    // Ô chữ ca không bị ép thành cột hẹp: nhãn đối soát xuống dòng khi hàng quá hẹp.
    expect(tester.getSize(find.text('12/11 · 11:16 · 2 đơn')).height, lessThan(150));
  });
}
