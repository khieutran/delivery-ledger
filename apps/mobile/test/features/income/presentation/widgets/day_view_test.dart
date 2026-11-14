import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/income/data/income_cache.dart';
import 'package:so_giao_hang/features/income/data/income_models.dart';
import 'package:so_giao_hang/features/income/data/income_repository.dart';
import 'package:so_giao_hang/features/income/presentation/controllers/income_controller.dart';
import 'package:so_giao_hang/features/income/presentation/screens/income_screen.dart';
import 'package:so_giao_hang/features/shift/data/shift_repository.dart';
import 'package:so_giao_hang/features/shift/presentation/controllers/shift_controller.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'open_shift_card_test.dart' show ShiftApi;

/// Máy chủ giả trả JSON như `GET /me/income/day` (specs/012 contracts/api.md).
class DayApi implements IncomeRepository {
  bool offline = false;
  final byDay = <String, Map<String, dynamic>>{};

  @override
  ApiClient get api => throw UnimplementedError();
  @override
  String? Function() get token =>
      () => null;

  @override
  Future<Map<String, dynamic>> day(String day) async {
    if (offline) throw const ConnectionException();
    return byDay[day] ?? {'day': day, 'wageVnd': 0, 'pending': false, 'orders': [], 'shifts': []};
  }

  @override
  Future<Map<String, dynamic>> month(String month) async {
    if (offline) throw const ConnectionException();
    return {'month': month, 'days': [], 'shifts': []};
  }
}

Map<String, dynamic> order(
  String id,
  String name, {
  bool first = false,
  int km = 0,
  int? meters,
  bool closed = false,
}) => {
  'id': id,
  'code': 'DH0001$id',
  'customerName': name,
  'completedAt': '2026-11-13T03:00:00.000Z',
  'firstOfDay': first,
  'orderFeeVnd': first ? 120000 : 100000,
  'kmFeeVnd': km,
  'meters': meters,
  'wageVnd': (first ? 120000 : 100000) + km,
  'closed': closed,
};

void main() {
  late Box<dynamic> box;
  late DayApi api;
  // 09:00 ngày 13/11/2026 giờ Việt Nam.
  final clock = DateTime.utc(2026, 11, 13, 2);
  var unsent = <UnsentIncome>[];

  Future<IncomeController> show(
    WidgetTester tester, {
    Size size = const Size(390, 900),
    double scale = 1,
    ShiftController? shift,
  }) async {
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
          child: Scaffold(
            body: IncomeScreen(controller: controller, shift: shift, unsent: () => unsent),
          ),
        ),
      ),
    );
    await controller.refresh();
    await shift?.load();
    await tester.pumpAndSettle();
    return controller;
  }

  String badge(WidgetTester tester) => tester
      .widgetList<Text>(find.textContaining(' đơn · '))
      .map((widget) => widget.data)
      .firstWhere((text) => text!.contains('đ'))!;

  setUp(() async {
    box = await Hive.openBox<dynamic>('day_view_test', bytes: Uint8List(0));
    api = DayApi();
    unsent = [];
    api.byDay['2026-11-13'] = {
      'day': '2026-11-13',
      'wageVnd': 231000,
      'pending': true,
      'orders': [order('40', 'chị Hồng', first: true, meters: 9500), order('41', 'anh Long', km: 11000, meters: 17200)],
      'shifts': [],
    };
    api.byDay['2026-11-12'] = {
      'day': '2026-11-12',
      'wageVnd': 220000,
      'pending': false,
      'orders': [order('32', 'Khách A', first: true, closed: true), order('33', 'Khách B', closed: true)],
      'shifts': [
        {'id': 's1', 'closedAt': '2026-11-12T04:16:00.000Z', 'orderCount': 2, 'wageVnd': 220000, 'reconciled': true},
      ],
    };
  });
  tearDown(() => box.close());

  testWidgets('đầu màn công hôm nay kèm chờ chốt ca; đơn có công và phần tách, không có cách trả hay tiền thu', (
    tester,
  ) async {
    await show(tester);
    expect(find.byKey(const Key('income-hero')), findsOneWidget);
    expect(find.textContaining('Công hôm nay'), findsOneWidget);
    expect(find.textContaining('chờ chốt ca'), findsWidgets);
    expect(find.text('231.000đ'), findsWidgets);
    expect(find.text('Hôm nay, 13/11/2026'), findsOneWidget);
    expect(find.text('Đơn đầu 120.000đ'), findsOneWidget);
    expect(find.text('Đơn sau 100.000đ + km 11.000đ (17,2 km)'), findsOneWidget);
    expect(find.text('111.000đ'), findsOneWidget);
    expect(find.textContaining('Tiền mặt'), findsNothing, reason: 'không có khối Ca đang mở khi không truyền ca làm');
    expect(find.textContaining('Chuyển khoản'), findsNothing);
    expect(find.textContaining('tip'), findsNothing);
    expect(tester.widget<IconButton>(find.byKey(const Key('income-next'))).onPressed, isNull);
  });

  testWidgets('đơn bấm hoàn thành trên máy mà chưa gửi: hiện với công tính sau khi gửi, không cộng vào số máy chủ', (
    tester,
  ) async {
    unsent = [const UnsentIncome(code: 'DH000199', customerName: 'cô Ba')];
    await show(tester);
    expect(find.text('cô Ba'), findsOneWidget);
    expect(find.text('công tính sau khi gửi'), findsOneWidget);
    expect(find.text('231.000đ'), findsWidgets);
  });

  testWidgets('lùi về hôm qua: đơn, ca đã chốt kèm nhãn đối soát; không có ca đang mở', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('income-prev')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Công ngày 12/11'), findsOneWidget);
    expect(find.textContaining('chờ chốt ca'), findsNothing);
    expect(find.text('Khách A'), findsOneWidget);
    expect(find.text('Chốt lúc 11:16 · 2 đơn'), findsOneWidget);
    expect(find.text('Đã đối soát'), findsOneWidget);
    expect(find.byKey(const Key('open-shift')), findsNothing);
    expect(tester.widget<IconButton>(find.byKey(const Key('income-next'))).onPressed, isNotNull);
  });

  testWidgets('mất mạng: hiện bản đã tải kèm giờ; chưa có bản lưu thì báo chưa có mạng', (tester) async {
    final controller = await show(tester);
    api.offline = true;
    await controller.loadDay();
    await tester.pumpAndSettle();
    expect(find.text('Chưa có mạng · số liệu lúc 09:00'), findsOneWidget);
    expect(find.text('chị Hồng'), findsOneWidget);
    await tester.tap(find.byKey(const Key('income-prev')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa có mạng. Cần có mạng'), findsOneWidget);
  });

  testWidgets('đơn hoàn thành: chỉ đếm riêng đơn chưa chốt ca; tất cả chưa chốt thì ghi chờ chốt ca', (tester) async {
    await show(tester);
    expect(badge(tester), '2 đơn · 231.000đ · chờ chốt ca');

    api.byDay['2026-11-13'] = {
      'day': '2026-11-13',
      'wageVnd': 451000,
      'pending': true,
      'orders': [
        order('30', 'Khách Sớm', first: true, closed: true),
        order('31', 'Khách Trưa', closed: true),
        order('40', 'chị Hồng', meters: 9500),
        order('41', 'anh Long', km: 11000, meters: 17200),
      ],
      'shifts': [],
    };
    await tester.pumpWidget(const SizedBox());
    await show(tester);
    expect(badge(tester), '4 đơn · 451.000đ · 2 chờ chốt ca');

    unsent = [const UnsentIncome(code: 'DH000199', customerName: 'cô Ba')];
    await tester.pumpWidget(const SizedBox());
    await show(tester);
    expect(badge(tester), '5 đơn · 451.000đ · 3 chờ chốt ca');
  });

  testWidgets('mất mạng có ca đang mở: dòng chưa có mạng chỉ hiện một lần', (tester) async {
    final shiftApi = ShiftApi();
    final shift = ShiftController(
      repository: ShiftRepository(api: shiftApi, token: () => 't'),
      pendingCompletions: () => const [],
      openOrders: () => 0,
      cache: IncomeCache(box, now: () => clock),
    );
    final controller = await show(tester, shift: shift);
    api.offline = true;
    shiftApi.offline = true;
    await controller.loadDay();
    await shift.load();
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa có mạng · số liệu lúc'), findsOneWidget);
    expect(find.byKey(const Key('income-offline')), findsOneWidget);
    expect(find.text('Chưa có mạng, cần có mạng để chốt ca'), findsOneWidget, reason: 'lý do tắt nút vẫn hiện');
  });

  testWidgets('màn 320 điểm chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(320, 640), scale: 1.5);
    expect(tester.takeException(), isNull);
  });
}
