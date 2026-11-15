import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/announcements/data/announcements_cache.dart';
import 'package:so_giao_hang/features/announcements/data/announcements_repository.dart';
import 'package:so_giao_hang/features/announcements/presentation/controllers/announcements_controller.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/announcement_models_test.dart' show announcementJson, listJson;

/// Máy chủ giả của thông báo: trả JSON thật, ghi lại các lần đánh dấu đọc.
class AnnouncementsApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = false;
  List<Map<String, dynamic>> items = [announcementJson(), announcementJson(id: 'a2', title: 'Họp đầu tháng')];
  final reads = <String>[];
  final removed = <String>{};

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (offline) throw const ConnectionException();
    if (method == 'GET' && path == '/me/announcements') {
      return listJson([
        for (final item in items)
          if (!removed.contains(item['id'])) {...item, 'read': reads.contains(item['id'])},
      ]);
    }
    final match = RegExp(r'^/me/announcements/([^/]+)/read$').firstMatch(path);
    if (method == 'POST' && match != null) {
      final id = match.group(1)!;
      if (removed.contains(id)) throw const ApiException('NOT_FOUND', 'Không tìm thấy thông báo', 404);
      if (!reads.contains(id)) reads.add(id);
      return null;
    }
    throw StateError('route lạ $method $path');
  }
}

void main() {
  late Box<dynamic> box;
  late AnnouncementsApi api;
  late AnnouncementsController controller;

  setUp(() async {
    box = await Hive.openBox<dynamic>('announcements_controller_test', bytes: Uint8List(0));
    api = AnnouncementsApi();
    controller = AnnouncementsController(
      repository: AnnouncementsRepository(api: api, token: () => 't'),
      cache: AnnouncementsCache(box, now: () => DateTime.utc(2026, 11, 14, 2, 5)),
    );
  });
  tearDown(() async {
    controller.dispose();
    await box.close();
  });

  test('tải danh sách và đếm chưa đọc', () async {
    await controller.load();
    expect(controller.items.map((item) => item.id), ['a1', 'a2']);
    expect(controller.unreadCount, 2);
    expect(controller.offlineAt, isNull);
  });

  test('mở khi mất mạng: số giảm ngay, xếp hàng đợi; có mạng thì gửi, gửi lại không lỗi', () async {
    await controller.load();
    api.offline = true;
    await controller.markRead('a1');
    expect(controller.unreadCount, 1);
    expect(controller.find('a1')!.read, isTrue);
    expect(box.get('readQueue'), ['a1']);

    // Khởi động lại khi vẫn mất mạng: dùng bản lưu, vẫn tính là đã đọc.
    await controller.load();
    expect(controller.offlineAt, DateTime.utc(2026, 11, 14, 2, 5));
    expect(controller.unreadCount, 1);

    api.offline = false;
    await controller.load();
    expect(api.reads, ['a1']);
    expect(box.get('readQueue'), isEmpty);
    expect(controller.unreadCount, 1);
    await controller.markRead('a1');
    expect(api.reads, ['a1']);
  });

  test('thông báo bị gỡ biến mất sau lần tải kế; đánh dấu đọc thông báo đã gỡ không lỗi', () async {
    await controller.load();
    api.offline = true;
    await controller.markRead('a2');
    api.offline = false;
    api.removed.add('a2');
    await controller.load();
    expect(controller.items.map((item) => item.id), ['a1']);
    expect(box.get('readQueue'), isEmpty);
  });

  test('mất mạng và chưa có bản lưu thì báo lỗi', () async {
    api.offline = true;
    await controller.load();
    expect(controller.items, isEmpty);
    expect(controller.error, isA<ConnectionException>());
  });

  test('đăng xuất xóa bản lưu và hàng đợi', () async {
    await controller.load();
    api.offline = true;
    await controller.markRead('a1');
    await controller.clear();
    expect(box.isEmpty, isTrue);
    expect(controller.items, isEmpty);
    expect(controller.unreadCount, 0);
  });
}
