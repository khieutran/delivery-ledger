import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/announcements/data/announcements_cache.dart';

import 'announcement_models_test.dart' show announcementJson, listJson;

void main() {
  late Box<dynamic> box;

  setUp(() async {
    box = await Hive.openBox<dynamic>('announcements_cache_test', bytes: Uint8List(0));
  });
  tearDown(() => box.close());

  test('lưu danh sách kèm giờ tải; hàng đợi đã đọc; xóa hết khi đăng xuất', () async {
    final cache = AnnouncementsCache(box, now: () => DateTime.utc(2026, 11, 14, 2, 5));
    expect(cache.list(), isNull);
    expect(cache.readQueue, isEmpty);

    await cache.putList(listJson([announcementJson(), announcementJson(id: 'a2')]));
    await cache.addRead('a1');
    await cache.addRead('a1');
    final saved = cache.list()!;
    expect(saved.items.map((item) => item.id), ['a1', 'a2']);
    expect(saved.fetchedAt, DateTime.utc(2026, 11, 14, 2, 5));
    expect(cache.readQueue, {'a1'});

    await cache.removeRead('a1');
    expect(cache.readQueue, isEmpty);
    await cache.addRead('a2');
    await cache.clear();
    expect(cache.list(), isNull);
    expect(cache.readQueue, isEmpty);
  });
}
