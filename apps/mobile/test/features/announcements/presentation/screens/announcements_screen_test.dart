import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/announcements/data/announcements_cache.dart';
import 'package:so_giao_hang/features/announcements/data/announcements_repository.dart';
import 'package:so_giao_hang/features/announcements/presentation/controllers/announcements_controller.dart';
import 'package:so_giao_hang/features/announcements/presentation/screens/announcement_screen.dart';
import 'package:so_giao_hang/features/announcements/presentation/screens/announcements_screen.dart';

import '../../../../support/test_app.dart';
import '../../data/announcement_models_test.dart' show announcementJson;
import '../controllers/announcements_controller_test.dart' show AnnouncementsApi;

void main() {
  late Box<dynamic> box;
  late AnnouncementsApi api;
  late AnnouncementsController controller;

  setUp(() async {
    box = await Hive.openBox<dynamic>('announcements_screen_test', bytes: Uint8List(0));
    api = AnnouncementsApi()
      ..items = [
        // 08:30 giờ Việt Nam, đã sửa ngày 15/11.
        announcementJson(editedAt: '2026-11-15T02:00:00.000Z'),
        announcementJson(id: 'a2', title: 'Họp đầu tháng', createdAt: '2026-11-13T10:00:00.000Z'),
      ];
    controller = AnnouncementsController(
      repository: AnnouncementsRepository(api: api, token: () => 't'),
      cache: AnnouncementsCache(box, now: () => DateTime.utc(2026, 11, 14, 2, 5)),
    );
  });
  tearDown(() async {
    controller.dispose();
    await box.close();
  });

  testWidgets('danh sách: số chưa đọc, chấm chưa đọc, giờ Việt Nam, "đã sửa"', (tester) async {
    await pumpScreen(tester, AnnouncementsScreen(controller: controller));
    expect(find.text('2 chưa đọc · mới nhất ở trên'), findsOneWidget);
    expect(find.byKey(const Key('announcement-a1')), findsOneWidget);
    expect(find.byKey(const Key('announcement-unread-a1')), findsOneWidget);
    expect(find.text('14/11/2026 · 08:30 · đã sửa'), findsOneWidget);
    expect(find.text('13/11/2026 · 17:00'), findsOneWidget);
  });

  testWidgets('mở thông báo: đủ nội dung, ngày sửa; quay lại thì hết chấm và số giảm', (tester) async {
    await pumpScreen(tester, AnnouncementsScreen(controller: controller));
    await tester.tap(find.byKey(const Key('announcement-a1')));
    await settle(tester);
    expect(find.byKey(const Key('announcement-detail')), findsOneWidget);
    expect(find.text('14/11/2026 · 08:30 · đã sửa 15/11/2026'), findsOneWidget);
    final detail = find.byKey(const Key('announcement-detail'));
    expect(
      find.descendant(of: detail, matching: find.textContaining('Anh chị nhận hàng trước 7:30 để kịp đơn sáng.')),
      findsOneWidget,
    );
    expect(api.reads, ['a1']);
    await tester.tap(find.byTooltip('Quay lại').last);
    await settle(tester);
    expect(find.text('1 chưa đọc · mới nhất ở trên'), findsOneWidget);
    expect(find.byKey(const Key('announcement-unread-a1')), findsNothing);
  });

  testWidgets('mất mạng: hiện bản lưu kèm giờ, mở vẫn đọc được và số giảm', (tester) async {
    await controller.load();
    api.offline = true;
    await pumpScreen(tester, AnnouncementsScreen(controller: controller));
    expect(find.text('Chưa có mạng · số liệu lúc 09:05'), findsOneWidget);
    await tester.tap(find.byKey(const Key('announcement-a2')));
    await settle(tester);
    expect(
      find.descendant(of: find.byKey(const Key('announcement-detail')), matching: find.text('Họp đầu tháng')),
      findsOneWidget,
    );
    expect(controller.unreadCount, 1);
  });

  testWidgets('mất mạng và chưa từng tải', (tester) async {
    api.offline = true;
    await pumpScreen(tester, AnnouncementsScreen(controller: controller));
    expect(find.text('Chưa có mạng. Cần có mạng để xem lần đầu.'), findsOneWidget);
  });

  testWidgets('mở thẳng màn đọc từ thông báo đẩy khi chưa tải danh sách', (tester) async {
    await pumpScreen(tester, AnnouncementScreen(controller: controller, id: 'a2'));
    expect(find.text('Họp đầu tháng'), findsOneWidget);
    expect(api.reads, ['a2']);
  });

  testWidgets('màn 320 điểm, chữ 1,5 lần không tràn', (tester) async {
    await pumpScreen(tester, AnnouncementsScreen(controller: controller), size: const Size(320, 640), textScale: 1.5);
    expect(tester.takeException(), isNull);
    await pumpScreen(
      tester,
      AnnouncementScreen(controller: controller, id: 'a1'),
      size: const Size(320, 640),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
  });
}
