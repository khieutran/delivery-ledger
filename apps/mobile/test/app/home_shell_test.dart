import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/announcements/data/announcements_cache.dart';
import 'package:so_giao_hang/features/announcements/data/announcements_repository.dart';
import 'package:so_giao_hang/features/announcements/presentation/controllers/announcements_controller.dart';
import 'package:so_giao_hang/features/announcements/presentation/screens/announcement_screen.dart';
import 'package:so_giao_hang/features/push/push_service.dart';
import 'package:so_giao_hang/features/schedule/data/schedule_cache.dart';
import 'package:so_giao_hang/features/schedule/data/schedule_repository.dart';
import 'package:so_giao_hang/features/schedule/presentation/controllers/schedule_controller.dart';
import 'package:so_giao_hang/features/schedule/presentation/screens/schedule_screen.dart';
import 'package:so_giao_hang/features/shift/presentation/controllers/shift_controller.dart';
import 'package:so_giao_hang/features/shift/data/shift_repository.dart';
import 'package:so_giao_hang/app/home_shell.dart';
import 'package:so_giao_hang/features/assigned_orders/data/contact_queue.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_orders_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import 'package:so_giao_hang/features/income/data/income_cache.dart';
import 'package:so_giao_hang/features/income/data/income_repository.dart';
import 'package:so_giao_hang/features/income/presentation/controllers/income_controller.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../features/announcements/presentation/controllers/announcements_controller_test.dart' show AnnouncementsApi;
import '../features/push/push_service_test.dart' show FakeMessaging;
import '../features/schedule/presentation/controllers/schedule_controller_test.dart' show ScheduleApi;
import '../support/test_app.dart';

void main() {
  late Directory directory;
  late Box<dynamic> ordersBox, contactsBox, incomeBox;
  late IncomeController income;
  late FakeApi api;
  late SessionController session;
  late AssignedOrdersController orders;
  late ContactQueue contacts;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('shell_test');
    Hive.init(directory.path);
    ordersBox = await Hive.openBox<dynamic>('assigned_orders', bytes: Uint8List(0));
    contactsBox = await Hive.openBox<dynamic>('pending_contacts', bytes: Uint8List(0));
    incomeBox = await Hive.openBox<dynamic>('income_cache', bytes: Uint8List(0));
    api = FakeApi();
    session = await testSession(api);
    contacts = ContactQueue(api: api, box: contactsBox, token: () => session.token);
    orders = AssignedOrdersController(
      CourierOrdersRepository(api: api, box: ordersBox, token: () => session.token),
      queue: contacts,
    );
    income = IncomeController(
      repository: IncomeRepository(api: api, token: () => session.token),
      cache: IncomeCache(incomeBox),
    );
  });
  tearDown(() async {
    contacts.dispose();
    orders.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  testWidgets('ba tab Giao Hàng, Thu nhập, Khác theo thứ tự; mở app ở Giao Hàng (Phase 012)', (tester) async {
    await pumpScreen(tester, HomeShell(session: session, orders: orders, contacts: contacts, income: income));
    final x = [
      for (final key in ['tab-orders', 'tab-income', 'tab-more']) tester.getCenter(find.byKey(Key(key))).dx,
    ];
    expect(x[0] < x[1] && x[1] < x[2], isTrue);
    expect(find.text('Thu nhập'), findsOneWidget);
    expect(find.byKey(const Key('income-screen')), findsNothing);
    await tester.tap(find.byKey(const Key('tab-income')));
    await settle(tester);
    expect(find.byKey(const Key('income-screen')), findsOneWidget);
    expect(find.text('Bắt đầu ca'), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);
    await tester.tap(find.byKey(const Key('tab-more')));
    await settle(tester);
    expect(find.text('Hồ sơ'), findsOneWidget);
  });

  testWidgets('tab Khác không còn mục Ca làm; chốt ca chỉ ở tab Thu nhập (Phase 012 US4)', (tester) async {
    final shift = ShiftController(
      repository: ShiftRepository(api: api, token: () => session.token),
      pendingCompletions: () => const [],
      openOrders: () => 0,
    );
    await pumpScreen(
      tester,
      HomeShell(session: session, orders: orders, contacts: contacts, income: income, shift: shift),
    );
    await tester.tap(find.byKey(const Key('tab-more')));
    await settle(tester);
    expect(find.text('Hồ sơ'), findsOneWidget);
    expect(find.byKey(const Key('more-shift')), findsNothing);
    expect(find.text('Ca làm'), findsNothing);
  });

  testWidgets('thanh tab không tràn với chữ 1,5 lần', (tester) async {
    await pumpScreen(
      tester,
      HomeShell(session: session, orders: orders, contacts: contacts, income: income),
      size: const Size(320, 568),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('đăng xuất xóa box đơn, liên hệ và bản lưu thu nhập', (tester) async {
    await ordersBox.put('snapshot', {'fetchedAt': '2026-11-08T02:00:00Z', 'orders': <dynamic>[]});
    await contactsBox.put('items', <String>[]);
    await incomeBox.put('month:2026-11', {'json': <String, dynamic>{}, 'fetchedAt': '2026-11-13T02:00:00Z'});
    await pumpScreen(tester, HomeShell(session: session, orders: orders, contacts: contacts, income: income));
    await tester.tap(find.byKey(const Key('tab-more')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('more-logout')));
    await settle(tester);
    expect(ordersBox.isEmpty, isTrue);
    expect(contactsBox.isEmpty, isTrue);
    expect(incomeBox.isEmpty, isTrue);
  });

  group('thông báo công ty (specs/013 US3)', () {
    late Box<dynamic> announcementsBox;
    late AnnouncementsController announcements;
    setUp(() async {
      announcementsBox = await Hive.openBox<dynamic>('announcements_cache', bytes: Uint8List(0));
      announcements = AnnouncementsController(
        repository: AnnouncementsRepository(api: AnnouncementsApi(), token: () => 't'),
        cache: AnnouncementsCache(announcementsBox),
      );
    });
    tearDown(() => announcements.dispose());

    testWidgets('mở app tải thông báo; tab Khác có số chưa đọc', (tester) async {
      await pumpScreen(
        tester,
        HomeShell(session: session, orders: orders, contacts: contacts, income: income, announcements: announcements),
      );
      expect(find.descendant(of: find.byKey(const Key('tab-more-unread')), matching: find.text('2')), findsOneWidget);
      await announcements.markRead('a1');
      await announcements.markRead('a2');
      await settle(tester);
      expect(find.byKey(const Key('tab-more-unread')), findsNothing);
    });

    testWidgets('bấm thông báo đẩy announcement/<id> mở thẳng màn đọc', (tester) async {
      final messaging = FakeMessaging();
      final prefs = await Hive.openBox<dynamic>('push_preferences', bytes: Uint8List(0));
      final push = PushService(
        gateway: messaging,
        api: api,
        prefs: prefs,
        sessionToken: () => session.token,
        platform: 'ANDROID',
        onRoute: (_) {},
        onBanner: (_) {},
        onReload: () {},
      );
      addTearDown(() async {
        await push.dispose();
        await messaging.refreshes.close();
        await messaging.foreground.close();
        await messaging.opened.close();
      });
      await pumpScreen(
        tester,
        HomeShell(
          session: session,
          orders: orders,
          contacts: contacts,
          income: income,
          push: push,
          announcements: announcements,
        ),
      );
      messaging.opened.add(const PushMessage(title: 'Thông báo mới', route: 'announcement/a2'));
      await settle(tester);
      await settle(tester);
      expect(find.byType(AnnouncementScreen), findsOneWidget);
      expect(find.text('Họp đầu tháng'), findsOneWidget);
    });

    testWidgets('đăng xuất xóa bản lưu thông báo', (tester) async {
      await pumpScreen(
        tester,
        HomeShell(session: session, orders: orders, contacts: contacts, income: income, announcements: announcements),
      );
      expect(announcementsBox.isEmpty, isFalse);
      await tester.tap(find.byKey(const Key('tab-more')));
      await settle(tester);
      await tester.tap(find.byKey(const Key('more-logout')));
      await settle(tester);
      expect(announcementsBox.isEmpty, isTrue);
    });
  });

  testWidgets('đăng xuất xóa bản lưu lịch làm việc (specs/014)', (tester) async {
    final scheduleBox = await Hive.openBox<dynamic>('schedule_cache', bytes: Uint8List(0));
    final schedule = ScheduleController(
      repository: ScheduleRepository(api: ScheduleApi(), token: () => 't'),
      cache: ScheduleCache(scheduleBox),
    );
    addTearDown(schedule.dispose);
    await scheduleBox.put('next', '2026-11-16');
    await pumpScreen(
      tester,
      HomeShell(session: session, orders: orders, contacts: contacts, income: income, schedule: schedule),
    );
    await tester.tap(find.byKey(const Key('tab-more')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('more-logout')));
    await settle(tester);
    expect(scheduleBox.isEmpty, isTrue);
  });

  testWidgets('bấm thông báo đẩy schedule?week=<thứ Hai> mở thẳng màn lịch đúng tuần (specs/014 US4)', (tester) async {
    final scheduleBox = await Hive.openBox<dynamic>('schedule_cache', bytes: Uint8List(0));
    final schedule = ScheduleController(
      repository: ScheduleRepository(api: ScheduleApi(), token: () => 't'),
      cache: ScheduleCache(scheduleBox),
      now: () => DateTime.utc(2026, 11, 16, 2),
    );
    addTearDown(schedule.dispose);
    final messaging = FakeMessaging();
    final prefs = await Hive.openBox<dynamic>('push_preferences', bytes: Uint8List(0));
    final push = PushService(
      gateway: messaging,
      api: api,
      prefs: prefs,
      sessionToken: () => session.token,
      platform: 'ANDROID',
      onRoute: (_) {},
      onBanner: (_) {},
      onReload: () {},
    );
    addTearDown(() async {
      await push.dispose();
      await messaging.refreshes.close();
      await messaging.foreground.close();
      await messaging.opened.close();
    });
    await pumpScreen(
      tester,
      HomeShell(session: session, orders: orders, contacts: contacts, income: income, push: push, schedule: schedule),
    );
    messaging.opened.add(
      const PushMessage(title: 'Lịch làm việc đã được điều chỉnh', route: 'schedule?week=2026-11-16'),
    );
    await settle(tester);
    await settle(tester);
    expect(find.byType(ScheduleScreen), findsOneWidget);
    expect(schedule.week?.weekStart, '2026-11-16');
  });
}
