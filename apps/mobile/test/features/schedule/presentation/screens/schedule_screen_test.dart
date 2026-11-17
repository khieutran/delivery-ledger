import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/schedule/data/schedule_cache.dart';
import 'package:so_giao_hang/features/schedule/data/schedule_repository.dart';
import 'package:so_giao_hang/features/schedule/presentation/controllers/schedule_controller.dart';
import 'package:so_giao_hang/features/schedule/presentation/screens/schedule_screen.dart';

import '../../../../support/test_app.dart';
import '../../data/schedule_models_test.dart' show weekJson;
import '../controllers/schedule_controller_test.dart' show ScheduleApi;

void main() {
  late Box<dynamic> box;
  late ScheduleApi api;
  late ScheduleController controller;

  setUp(() async {
    box = await Hive.openBox<dynamic>('schedule_screen_test', bytes: Uint8List(0));
    api = ScheduleApi()..weeks['2026-11-16'] = weekJson(lockedDays: 1);
    controller = ScheduleController(
      repository: ScheduleRepository(api: api, token: () => 't'),
      cache: ScheduleCache(box, now: () => DateTime.utc(2026, 11, 15, 2, 5)),
      now: () => DateTime.utc(2026, 11, 15, 2),
    );
  });
  tearDown(() async {
    controller.dispose();
    await box.close();
  });

  testWidgets('hai tab tuần, ngày khóa, ca có đơn, trạng thái gửi; đổi ca rồi gửi', (tester) async {
    await pumpScreen(tester, ScheduleScreen(controller: controller));
    expect(find.text('Tuần sau\n16/11–22/11'), findsOneWidget);
    expect(find.text('Tuần này\n9/11–15/11'), findsOneWidget);
    expect(find.text('Đã gửi lúc 14/11/2026 · 20:30'), findsOneWidget);
    expect(find.text('4 ca'), findsOneWidget);
    expect(find.text('Đã khóa · muốn đổi, báo quản lý'), findsOneWidget);
    expect(find.text('Đổi được tới 12:00 16/11'), findsOneWidget);

    await tester.tap(find.byKey(const Key('shift-2026-11-16-morning')));
    await settle(tester);
    expect(find.text('Ngày này đã khóa. Muốn đổi, báo quản lý.'), findsOneWidget);
    // Chờ thông báo nhỏ tự tắt để không che ô ở mép dưới.
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('shift-2026-11-18-afternoon')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('shift-2026-11-18-afternoon-orders')), findsOneWidget);
    await tester.tap(find.byKey(const Key('shift-2026-11-18-afternoon')));
    await settle(tester);
    expect(find.text('Đã có đơn DH000160 ca này. Báo quản lý để chia lại.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);

    await tester.scrollUntilVisible(
      find.byKey(const Key('shift-2026-11-20-morning')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('shift-2026-11-20-morning')));
    await settle(tester);
    expect(controller.week!.shiftCount, 5);
    await tester.tap(find.byKey(const Key('schedule-send')));
    await settle(tester);
    expect(find.text('Đã gửi lịch, có hiệu lực ngay'), findsOneWidget);
    expect(api.puts, hasLength(1));
  });

  testWidgets('tuần này đã khóa hết: không có nút nhanh, nút gửi tắt', (tester) async {
    await pumpScreen(tester, ScheduleScreen(controller: controller));
    await tester.tap(find.byKey(const Key('schedule-week-this')));
    await settle(tester);
    expect(find.byKey(const Key('schedule-all')), findsNothing);
    expect(find.text('Tuần này đã khóa'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('schedule-send'))).onPressed, isNull);
  });

  testWidgets('mở thẳng một tuần từ thông báo đẩy', (tester) async {
    await pumpScreen(tester, ScheduleScreen(controller: controller, initialWeek: '2026-11-09'));
    await settle(tester);
    expect(controller.week!.weekStart, '2026-11-09');
  });

  testWidgets('mất mạng có bản lưu: dòng info-offline giờ Việt Nam', (tester) async {
    await ScheduleCache(box, now: () => DateTime.utc(2026, 11, 15, 2, 5)).put(weekJson());
    await ScheduleCache(box).rememberNextWeek('2026-11-16');
    api.offline = true;
    await pumpScreen(tester, ScheduleScreen(controller: controller));
    expect(find.text('Chưa có mạng · số liệu lúc 09:05'), findsOneWidget);
  });

  testWidgets('màn 320 điểm, chữ 1,5 lần không tràn', (tester) async {
    await pumpScreen(tester, ScheduleScreen(controller: controller), size: const Size(320, 640), textScale: 1.5);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
