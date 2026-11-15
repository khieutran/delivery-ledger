import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/announcements/data/announcements_cache.dart';
import 'package:so_giao_hang/features/announcements/data/announcements_repository.dart';
import 'package:so_giao_hang/features/announcements/presentation/controllers/announcements_controller.dart';
import 'package:so_giao_hang/features/announcements/presentation/screens/announcements_screen.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_cache.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang/features/catalog/presentation/controllers/catalog_controller.dart';
import 'package:so_giao_hang/features/catalog/presentation/screens/catalog_screen.dart';
import 'package:so_giao_hang/features/catalog/presentation/screens/company_screen.dart';
import 'package:so_giao_hang/features/more/presentation/screens/more_page.dart';
import 'package:so_giao_hang/features/schedule/data/schedule_cache.dart';
import 'package:so_giao_hang/features/schedule/data/schedule_repository.dart';
import 'package:so_giao_hang/features/schedule/presentation/controllers/schedule_controller.dart';
import 'package:so_giao_hang/features/schedule/presentation/screens/schedule_screen.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../support/test_app.dart';
import '../../../announcements/presentation/controllers/announcements_controller_test.dart' show AnnouncementsApi;
import '../../../catalog/data/catalog_repository_test.dart' show CatalogApi;
import '../../../schedule/presentation/controllers/schedule_controller_test.dart' show ScheduleApi;

void main() {
  late FakeApi api;
  late SessionController session;

  Future<void> show(WidgetTester tester, {VoidCallback? onCheckConnection}) async {
    api = FakeApi();
    session = await testSession(api);
    await pumpScreen(tester, MorePage(controller: session, onCheckConnection: onCheckConnection ?? () {}));
  }

  testWidgets('hiện tên và số điện thoại của nhân viên', (tester) async {
    await show(tester);
    expect(find.text('Nhân Viên Mẫu'), findsOneWidget);
    expect(find.text('0900000002'), findsOneWidget);
  });

  testWidgets('mở được hồ sơ', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('more-profile')));
    await settle(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('mở được đổi mật khẩu', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('more-password')));
    await settle(tester);
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
  });

  testWidgets('bấm kiểm tra kết nối gọi đúng hành động', (tester) async {
    var opened = false;
    await show(tester, onCheckConnection: () => opened = true);
    await tester.tap(find.byKey(const Key('more-connection')));
    expect(opened, isTrue);
  });

  testWidgets('đăng xuất kết thúc phiên', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('more-logout')));
    await settle(tester);
    expect(api.calls, contains('POST /auth/logout'));
    expect(session.status, SessionStatus.signedOut);
  });

  testWidgets('mục Thông báo đứng trên Hồ sơ, có số chưa đọc, mở danh sách (specs/013 US3)', (tester) async {
    final box = await Hive.openBox<dynamic>('more_announcements_test', bytes: Uint8List(0));
    addTearDown(box.close);
    final announcements = AnnouncementsController(
      repository: AnnouncementsRepository(api: AnnouncementsApi(), token: () => 't'),
      cache: AnnouncementsCache(box),
    );
    addTearDown(announcements.dispose);
    await announcements.load();
    api = FakeApi();
    session = await testSession(api);
    await pumpScreen(tester, MorePage(controller: session, onCheckConnection: () {}, announcements: announcements));
    final item = find.byKey(const Key('more-announcements'));
    expect(item, findsOneWidget);
    expect(tester.getTopLeft(item).dy < tester.getTopLeft(find.byKey(const Key('more-profile'))).dy, isTrue);
    expect(find.descendant(of: find.byKey(const Key('more-unread')), matching: find.text('2')), findsOneWidget);
    await tester.tap(item);
    await settle(tester);
    expect(find.byType(AnnouncementsScreen), findsOneWidget);
  });

  testWidgets('không có số khi đã đọc hết', (tester) async {
    final box = await Hive.openBox<dynamic>('more_announcements_read_test', bytes: Uint8List(0));
    addTearDown(box.close);
    final source = AnnouncementsApi()..reads.addAll(['a1', 'a2']);
    final announcements = AnnouncementsController(
      repository: AnnouncementsRepository(api: source, token: () => 't'),
      cache: AnnouncementsCache(box),
    );
    addTearDown(announcements.dispose);
    await announcements.load();
    api = FakeApi();
    session = await testSession(api);
    await pumpScreen(tester, MorePage(controller: session, onCheckConnection: () {}, announcements: announcements));
    expect(find.byKey(const Key('more-unread')), findsNothing);
  });

  testWidgets('mục Gói và mẫu mở danh mục (specs/013 US4)', (tester) async {
    final box = await Hive.openBox<dynamic>('more_catalog_test', bytes: Uint8List(0));
    addTearDown(box.close);
    final catalog = CatalogController(CatalogRepository(api: CatalogApi(), token: () => 't', cache: CatalogCache(box)));
    addTearDown(catalog.dispose);
    api = FakeApi();
    session = await testSession(api);
    await pumpScreen(tester, MorePage(controller: session, onCheckConnection: () {}, catalog: catalog));
    expect(find.text('Gói và mẫu'), findsOneWidget);
    await tester.tap(find.byKey(const Key('more-catalog')));
    await settle(tester);
    expect(find.byType(CatalogScreen), findsOneWidget);
  });

  testWidgets('mục Công ty mở màn Công ty (specs/013 US5)', (tester) async {
    final box = await Hive.openBox<dynamic>('more_company_test', bytes: Uint8List(0));
    addTearDown(box.close);
    final catalog = CatalogController(CatalogRepository(api: CatalogApi(), token: () => 't', cache: CatalogCache(box)));
    addTearDown(catalog.dispose);
    api = FakeApi();
    session = await testSession(api);
    await pumpScreen(tester, MorePage(controller: session, onCheckConnection: () {}, catalog: catalog));
    await tester.tap(find.byKey(const Key('more-company')));
    await settle(tester);
    expect(find.byType(CompanyScreen), findsOneWidget);
  });

  testWidgets('mục Lịch làm việc đứng đầu khối tra cứu, mở màn lịch (specs/014 US1)', (tester) async {
    final box = await Hive.openBox<dynamic>('more_schedule_test', bytes: Uint8List(0));
    addTearDown(box.close);
    final catalogBox = await Hive.openBox<dynamic>('more_schedule_catalog_test', bytes: Uint8List(0));
    addTearDown(catalogBox.close);
    final schedule = ScheduleController(
      repository: ScheduleRepository(api: ScheduleApi(), token: () => 't'),
      cache: ScheduleCache(box),
      now: () => DateTime.utc(2026, 11, 15, 2),
    );
    addTearDown(schedule.dispose);
    final catalog = CatalogController(
      CatalogRepository(api: CatalogApi(), token: () => 't', cache: CatalogCache(catalogBox)),
    );
    addTearDown(catalog.dispose);
    api = FakeApi();
    session = await testSession(api);
    await pumpScreen(
      tester,
      MorePage(controller: session, onCheckConnection: () {}, catalog: catalog, schedule: schedule),
    );
    final item = find.byKey(const Key('more-schedule'));
    expect(tester.getTopLeft(item).dy < tester.getTopLeft(find.byKey(const Key('more-catalog'))).dy, isTrue);
    await tester.tap(item);
    await settle(tester);
    expect(find.byType(ScheduleScreen), findsOneWidget);
  });
}
