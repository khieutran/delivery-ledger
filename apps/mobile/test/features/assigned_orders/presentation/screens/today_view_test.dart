import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_orders_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_queue.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/run_controller.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/screens/today_view.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/appear_once.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/lifted_card.dart';

import '../../../../support/run_fakes.dart';
import 'package:so_giao_hang/features/assigned_orders/data/local_completions.dart';

import '../controllers/assigned_orders_controller_test.dart' show FakeApi, order, vn;

/// Một đơn đã bấm hoàn thành trên máy mà chưa gửi.
class _UnsentCompletion implements LocalCompletions {
  _UnsentCompletion(this.id);

  final String id;

  @override
  String statusOf(String orderId, String status) => orderId == id ? 'COMPLETED' : status;
  @override
  bool isUnsynced(String orderId) => orderId == id;
  @override
  DateTime? completedAt(String orderId) => orderId == id ? DateTime.utc(2026, 11, 11, 3) : null;
  @override
  bool reportReady(String orderId) => false;
}

void main() {
  late Directory directory;
  late FakeApi api;
  late DateTime now;
  late AssignedOrdersController controller;
  late RunController runs;
  late List<String> events;
  late List<Uri> opened;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('today_view_test');
    Hive.init(directory.path);
    final box = await Hive.openBox<dynamic>('assigned_orders', bytes: Uint8List(0));
    final runBox = await Hive.openBox<dynamic>('delivery_runs', bytes: Uint8List(0));
    api = FakeApi();
    now = vn(11, 8);
    events = [];
    opened = [];
    controller = AssignedOrdersController(
      CourierOrdersRepository(api: api, box: box, token: () => 't'),
      now: () => now,
    );
    runs = RunController(
      repository: RunRepository(runBox),
      queue: RunQueue(api: RecordingApi(), box: runBox, token: () => 't'),
      tracker: FakeTracker(),
      camera: FakeCamera(),
      now: () => now.toUtc(),
    );
    controller
      ..statusOf = runs.statusOf
      ..activeOrderId = (() => runs.active?.orderId);
  });
  tearDown(() async {
    controller.dispose();
    runs.queue.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  /// Chạy phần bất đồng bộ thật (Hive, hàng chờ) rồi dựng lại.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
    }
  }

  Future<void> show(
    WidgetTester tester, {
    void Function(CourierOrder order)? onComplete,
    VoidCallback? onOpenIncome,
  }) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(controller.refresh);
    await tester.pumpWidget(
      MaterialApp(
        // Thẻ trễ chớp liên tục; hiệu ứng có test riêng, ở đây tắt để pumpAndSettle dừng được.
        builder: (context, child) =>
            MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: child!),
        home: Scaffold(
          body: TodayView(
            controller: controller,
            runs: runs,
            onOpen: (CourierOrder order) async => events.add('open ${order.id}'),
            onCall: (CourierOrder order) => events.add('call ${order.id}'),
            onShowPending: () => events.add('pending'),
            onComplete: onComplete,
            onOpenIncome: onOpenIncome,
            launch: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
        ),
      ),
    );
    await settle(tester);
  }

  List<String> cardOrder(WidgetTester tester) {
    final cards = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> && (widget.key! as ValueKey<String>).value.startsWith('delivery-card-'),
    );
    final found = cards.evaluate().map((element) => element.widget.key! as ValueKey<String>).toList()
      ..sort((a, b) => tester.getTopLeft(find.byKey(a)).dy.compareTo(tester.getTopLeft(find.byKey(b)).dy));
    return [for (final key in found) key.value.substring('delivery-card-'.length)];
  }

  testWidgets('dòng ngày có âm lịch và nút Cả tuyến; thẻ theo thứ tự tuyến, có số', (tester) async {
    api.items = [
      order('1', '2026-11-11', time: '09:00'),
      order('2', '2026-11-11', time: '10:00'),
      order('3', '2026-11-12'),
    ];
    api.routeOrder['2026-11-11'] = ['2', '1'];
    await show(tester);
    expect(find.textContaining('11/11/2026 · '), findsOneWidget);
    expect(find.textContaining('âm'), findsOneWidget);
    expect(find.byKey(const Key('whole-route')), findsOneWidget);
    expect(cardOrder(tester), ['2', '1']);
    expect(find.descendant(of: find.byKey(const Key('delivery-card-2')), matching: find.text('1')), findsOneWidget);
  });

  testWidgets('Xuất phát nền đặc chỉ ở đơn chưa tới đầu tiên khi chưa chạy đơn nào', (tester) async {
    api.items = [
      order('1', '2026-11-11', status: 'ARRIVED', arrivedAt: '2026-11-11T01:30:00.000Z'),
      order('2', '2026-11-11'),
      order('3', '2026-11-11'),
    ];
    await show(tester);
    expect(find.byKey(const Key('run-start-1')), findsNothing);
    expect(tester.widget(find.byKey(const Key('run-start-2'))), isA<FilledButton>());
    expect(tester.widget(find.byKey(const Key('run-start-3'))), isA<OutlinedButton>());

    await tester.runAsync(() => runs.start(controller.today().stops[1]));
    await settle(tester);
    expect(find.byKey(const Key('run-arrive-2')), findsOneWidget);
    expect(tester.widget(find.byKey(const Key('run-start-3'))), isA<OutlinedButton>());
  });

  testWidgets('đơn đang chạy từ hôm trước nằm trên cùng, không số, ghi ngày hẹn', (tester) async {
    api.items = [order('1', '2026-11-11')];
    api.extra['9'] = order('9', '2026-11-10', status: 'ON_THE_WAY');
    await tester.runAsync(() => runs.start(CourierOrder.fromJson(api.extra['9']!)));
    await show(tester);
    expect(cardOrder(tester), ['9', '1']);
    expect(find.text('Hẹn 10/11'), findsOneWidget);
    expect(find.byKey(const Key('run-arrive-9')), findsOneWidget);
  });

  testWidgets('chạm thẻ mở chi tiết; nút Gọi gọi khách', (tester) async {
    api.items = [
      {
        ...order('1', '2026-11-11'),
        'phones': ['0900000001'],
      },
    ];
    await show(tester);
    await tester.tap(find.text('Khách 1'));
    await tester.tap(find.byKey(const Key('run-call-1')));
    expect(events, ['open 1', 'call 1']);
  });

  testWidgets('Chỉ đường: đơn đầu đi từ công ty, đơn sau đi từ đơn trước', (tester) async {
    api.items = [order('1', '2026-11-11'), order('2', '2026-11-11')];
    await show(tester);
    await tester.tap(find.byKey(const Key('run-maps-1')));
    await tester.tap(find.byKey(const Key('run-maps-2')));
    expect(opened.first.queryParameters['origin'], '1 Nguyễn Huệ');
    expect(opened.last.queryParameters['origin'], contains('1 Lê Lợi'));
    expect(opened.last.queryParameters['destination'], contains('2 Lê Lợi'));
  });

  testWidgets('hôm nay chưa có đơn thì báo và có nút sang tab Chờ liên hệ', (tester) async {
    api.items = [order('3', '2026-11-12')];
    await show(tester);
    expect(find.text('Hôm nay chưa có đơn giao'), findsOneWidget);
    await tester.tap(find.byKey(const Key('show-pending')));
    expect(events, ['pending']);
  });

  testWidgets('mỗi phút tính lại: gần trễ đếm xuống, qua giờ hẹn thì tự chuyển trễ', (tester) async {
    now = vn(11, 9, 0);
    api.items = [order('1', '2026-11-11', time: '09:10'), order('2', '2026-11-11', time: '08:50')];
    await show(tester);
    expect(find.text('Còn 10 phút'), findsOneWidget);
    expect(find.text('Trễ 10 phút'), findsOneWidget);
    expect(controller.deliveryCounts().late, 1);

    now = vn(11, 9, 1);
    controller.tick();
    await tester.pump();
    expect(find.text('Còn 9 phút'), findsOneWidget);

    now = vn(11, 9, 10);
    controller.tick();
    await tester.pump();
    expect(find.text('Gần trễ'), findsNothing);
    expect(find.text('Trễ 1 phút'), findsOneWidget);
    expect(controller.deliveryCounts().late, 2);
  });

  testWidgets('đơn đã giao không cảnh báo', (tester) async {
    now = vn(11, 9, 30);
    api.items = [order('1', '2026-11-11', time: '09:00', status: 'ARRIVED', arrivedAt: '2026-11-11T02:20:00.000Z')];
    await show(tester);
    expect(find.byKey(const Key('late-banner-1')), findsNothing);
  });

  group('giữ lâu rồi kéo để đổi thứ tự', () {
    Future<void> drag(WidgetTester tester, String id, double dy, {bool hold = true}) async {
      final gesture = await tester.startGesture(tester.getCenter(find.text('Khách $id')));
      if (hold) await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(Offset(0, dy / 10));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await settle(tester);
    }

    setUp(() {
      api.items = [
        order('1', '2026-11-11', status: 'ARRIVED', arrivedAt: '2026-11-11T01:30:00.000Z'),
        order('2', '2026-11-11'),
        order('3', '2026-11-11'),
        order('4', '2026-11-11'),
      ];
    });

    double height(WidgetTester tester, String id) => tester.getSize(find.byKey(Key('delivery-card-$id'))).height + 12;

    testWidgets('giữ rồi kéo đơn 4 lên trên đơn 2: thứ tự đổi, lưu lên máy chủ, đơn đã giao vẫn đứng đầu', (
      tester,
    ) async {
      await show(tester);
      await drag(tester, '4', -(height(tester, '2') + height(tester, '3')) - 10);
      expect(cardOrder(tester), ['1', '4', '2', '3']);
      expect(api.confirmed.last, ['1', '4', '2', '3']);
      expect(find.descendant(of: find.byKey(const Key('delivery-card-4')), matching: find.text('2')), findsOneWidget);
    });

    testWidgets('bắt đầu kéo thì rung nhẹ đúng một lần, thẻ nổi lên có bóng (specs/010 US3)', (tester) async {
      final haptics = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await show(tester);
      expect(tester.widget<ReorderableListView>(find.byType(ReorderableListView)).proxyDecorator, liftedCardDecorator);
      final gesture = await tester.startGesture(tester.getCenter(find.text('Khách 3')));
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 300));
      expect(haptics, ['HapticFeedbackType.lightImpact']);
      expect(find.byKey(const Key('lifted-shadow')), findsOneWidget);
      await gesture.up();
      await settle(tester);
      expect(haptics, hasLength(1));
    });

    testWidgets('giữ lâu thẻ đã giao thì không rung', (tester) async {
      final haptics = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await show(tester);
      await drag(tester, '1', 200);
      expect(haptics, isEmpty);
    });

    testWidgets('lướt nhanh không giữ thì chỉ cuộn, không đổi thứ tự', (tester) async {
      await show(tester);
      await drag(tester, '4', -300, hold: false);
      expect(cardOrder(tester), ['1', '2', '3', '4']);
      expect(api.confirmed, isEmpty);
    });

    testWidgets('không thả được lên trên đơn đã giao; đơn đã giao không nhấc được', (tester) async {
      await show(tester);
      await drag(tester, '3', -(height(tester, '1') + height(tester, '2')) - 40);
      expect(cardOrder(tester).first, '1');
      await drag(tester, '1', 400);
      expect(cardOrder(tester).first, '1');
    });

    testWidgets('mất mạng vẫn đổi được, thẻ giữ thứ tự mới', (tester) async {
      await show(tester);
      api.offline = true;
      await drag(tester, '4', -(height(tester, '2') + height(tester, '3')) - 10);
      expect(cardOrder(tester), ['1', '4', '2', '3']);
      expect(api.confirmed, isEmpty);
    });

    testWidgets('thẻ chưa giao có thao tác Đưa lên trước, Đưa xuống sau cho trình đọc màn hình', (tester) async {
      final handle = tester.ensureSemantics();
      await show(tester);
      final data = tester.getSemantics(find.byKey(const Key('delivery-card-3'))).getSemanticsData();
      final labels = [
        for (final id in data.customSemanticsActionIds ?? <int>[]) CustomSemanticsAction.getAction(id)!.label,
      ];
      expect(labels, containsAll(['Đưa lên trước', 'Đưa xuống sau']));
      handle.dispose();
    });
  });

  testWidgets('không có Chốt tuyến; Cả tuyến mở bản đồ từ công ty qua các đơn chưa tới theo thứ tự hiện tại', (
    tester,
  ) async {
    api.items = [
      order('1', '2026-11-11', status: 'ARRIVED', arrivedAt: '2026-11-11T01:30:00.000Z'),
      order('2', '2026-11-11'),
      order('3', '2026-11-11'),
    ];
    api.routeOrder['2026-11-11'] = ['1', '3', '2'];
    await show(tester);
    expect(find.byKey(const Key('route-confirm')), findsNothing);
    expect(find.text('Chốt tuyến'), findsNothing);
    await tester.tap(find.byKey(const Key('whole-route')));
    final uri = opened.single;
    expect(uri.queryParameters['origin'], '1 Nguyễn Huệ');
    expect(uri.queryParameters['waypoints'], contains('3 Lê Lợi'));
    expect(uri.queryParameters['destination'], contains('2 Lê Lợi'));
    expect(uri.toString(), isNot(contains('1%20L%C3%AA')));
  });

  group('vuốt mượt (specs/010 US2)', () {
    AppearOnce appear(WidgetTester tester, String id) => tester.widget<AppearOnce>(
      find.ancestor(of: find.byKey(Key('delivery-card-$id')), matching: find.byType(AppearOnce)),
    );

    testWidgets('tải lại có đơn mới: chỉ thẻ mới có hiệu ứng xuất hiện, thẻ cũ thì không', (tester) async {
      api.items = [order('1', '2026-11-11', time: '09:00'), order('2', '2026-11-11', time: '10:00')];
      await show(tester);
      expect(appear(tester, '1').animate, isFalse);
      expect(appear(tester, '2').animate, isFalse);
      api.items = [...api.items, order('3', '2026-11-11', time: '11:00')];
      await tester.runAsync(controller.refresh);
      await settle(tester);
      expect(appear(tester, '3').animate, isTrue);
      expect(appear(tester, '1').animate, isFalse);
    });

    testWidgets('tải lại giữ nguyên vị trí đang xem', (tester) async {
      api.items = [
        for (var i = 1; i <= 12; i++) order('$i', '2026-11-11', time: '${(8 + i).toString().padLeft(2, '0')}:00'),
      ];
      await show(tester);
      tester.view.physicalSize = const Size(390, 700);
      await tester.pump();
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await settle(tester);
      final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
      final before = position.pixels;
      expect(before, greaterThan(0));
      api.items = [...api.items, order('13', '2026-11-11', time: '22:00')];
      await tester.runAsync(controller.refresh);
      await settle(tester);
      expect(tester.state<ScrollableState>(find.byType(Scrollable).first).position.pixels, before);
    });
  });

  group('hoàn thành đơn (Phase 6)', () {
    testWidgets('đơn đã tới có nút Ảnh báo cáo mở màn hoàn thành; đơn hoàn thành có nhãn, không nút, không kéo', (
      tester,
    ) async {
      api.items = [
        order('1', '2026-11-11', status: 'COMPLETED', arrivedAt: '2026-11-11T01:30:00.000Z', time: '08:30'),
        order('2', '2026-11-11', status: 'ARRIVED', arrivedAt: '2026-11-11T02:30:00.000Z', time: '09:30'),
        order('3', '2026-11-11', time: '14:00'),
      ];
      await show(tester, onComplete: (order) => events.add('complete ${order.id}'));
      expect(find.byKey(const Key('primary-report-2')), findsOneWidget);
      await tester.tap(find.byKey(const Key('primary-report-2')));
      expect(events, contains('complete 2'));
      await tester.tap(find.byKey(const Key('section-done')));
      await settle(tester);
      expect(find.byKey(const Key('done-tag-1')), findsOneWidget);
      expect(find.textContaining('Hoàn thành'), findsWidgets);
      expect(find.byKey(const Key('run-call-1')), findsNothing);
      expect(cardOrder(tester), ['2', '3', '1'], reason: 'đơn hoàn thành nằm ở mục Đã giao bên dưới');
    });

    testWidgets('không truyền màn hoàn thành thì thẻ đã tới không có nút chính', (tester) async {
      api.items = [order('2', '2026-11-11', status: 'ARRIVED', arrivedAt: '2026-11-11T02:30:00.000Z')];
      await show(tester);
      expect(find.byKey(const Key('primary-report-2')), findsNothing);
    });
  });

  group('hai mục Đang giao / Đã giao (Phase 012 US3)', () {
    Map<String, dynamic> done(String id, String time, int wage) => {
      ...order(id, '2026-11-11', status: 'COMPLETED', arrivedAt: '2026-11-11T01:30:00.000Z', time: time),
      'wage': {'totalVnd': wage},
      'completion': {'completedAt': '2026-11-11T0${id.length}:10:00.000Z', 'method': 'CASH'},
    };

    testWidgets('Đang giao mở sẵn, Đã giao thu gọn có tổng công; bấm tiêu đề để mở hoặc đóng', (tester) async {
      api.items = [
        done('1', '08:00', 120000),
        order('2', '2026-11-11', status: 'ARRIVED', arrivedAt: '2026-11-11T02:30:00.000Z', time: '09:30'),
        order('3', '2026-11-11', time: '14:00'),
      ];
      await show(tester);
      expect(
        find.descendant(of: find.byKey(const Key('section-going')), matching: find.text('Đang giao')),
        findsOneWidget,
      );
      expect(find.descendant(of: find.byKey(const Key('section-going')), matching: find.text('2')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('section-done')), matching: find.text('1')), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('section-done')), matching: find.text('công 120.000đ')),
        findsOneWidget,
      );
      expect(cardOrder(tester), ['2', '3']);
      expect(
        tester.getTopLeft(find.byKey(const Key('section-done'))).dy,
        greaterThan(tester.getTopLeft(find.byKey(const Key('delivery-card-3'))).dy),
      );
      await tester.tap(find.byKey(const Key('section-done')));
      await settle(tester);
      expect(cardOrder(tester), ['2', '3', '1']);
      await tester.tap(find.byKey(const Key('section-going')));
      await settle(tester);
      expect(cardOrder(tester), ['1']);
      expect(_closeShiftButton, findsNothing);
    });

    testWidgets('đơn vừa hoàn thành trên máy (chưa gửi) chuyển ngay sang mục Đã giao', (tester) async {
      api.items = [
        order('2', '2026-11-11', status: 'ARRIVED', arrivedAt: '2026-11-11T02:30:00.000Z'),
        order('3', '2026-11-11'),
      ];
      runs.completions = _UnsentCompletion('2');
      await show(tester);
      expect(cardOrder(tester), ['3']);
      expect(find.descendant(of: find.byKey(const Key('section-done')), matching: find.text('1')), findsOneWidget);
    });

    testWidgets('giao hết: ô Đã giao hết đơn hôm nay chỉ sang tab Thu nhập, không có nút Chốt ca, vẫn có Cả tuyến', (
      tester,
    ) async {
      api.items = [done('1', '08:00', 120000)];
      await show(tester, onOpenIncome: () => events.add('income'));
      expect(find.byKey(const Key('all-delivered')), findsOneWidget);
      expect(find.text('Đã giao hết đơn hôm nay'), findsOneWidget);
      expect(_closeShiftButton, findsNothing);
      expect(find.byKey(const Key('whole-route')), findsOneWidget);
      await tester.tap(find.byKey(const Key('open-income')));
      expect(events, contains('income'));
    });

    testWidgets('đơn quá hạn mang sang nằm đầu mục Đang giao', (tester) async {
      api.items = [order('2', '2026-11-11', time: '09:00')];
      api.extra['9'] = order('9', '2026-11-10', status: 'ON_THE_WAY');
      await tester.runAsync(() => runs.start(CourierOrder.fromJson(api.extra['9']!)));
      await show(tester);
      expect(cardOrder(tester), ['9', '2']);
      expect(
        tester.getTopLeft(find.byKey(const Key('section-going'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const Key('delivery-card-2'))).dy),
      );
    });

    testWidgets('20 đơn (12 đã giao, 8 chưa giao): 8 thẻ chưa giao hiện ngay dưới tiêu đề Đang giao (SC-003)', (
      tester,
    ) async {
      api.items = [
        for (var i = 1; i <= 12; i++) done('d$i', '08:${(i + 10).toString()}', 100000),
        for (var i = 1; i <= 8; i++) order('o$i', '2026-11-11', time: '1${i % 10}:00'),
      ];
      await show(tester);
      final cards = cardOrder(tester);
      expect(cards, hasLength(8));
      expect(cards.every((id) => id.startsWith('o')), isTrue);
      expect(find.descendant(of: find.byKey(const Key('section-done')), matching: find.text('12')), findsOneWidget);
    });
  });
}

/// Nút Chốt ca ("Chốt ca" hoặc "Chốt ca (n đơn)"); chỉ có ở tab Thu nhập (Phase 012).
final _closeShiftButton = find.byWidgetPredicate(
  (widget) => widget is Text && RegExp(r'^Chốt ca( \(|$)').hasMatch(widget.data ?? ''),
);
