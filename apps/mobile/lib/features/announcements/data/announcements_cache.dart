import 'package:hive/hive.dart';

import 'announcement_models.dart';

/// Danh sách đã tải gần nhất và giờ tải.
class CachedAnnouncements {
  const CachedAnnouncements(this.items, this.fetchedAt);

  final List<CourierAnnouncement> items;
  final DateTime fetchedAt;
}

/// Bản lưu thông báo (box `announcements_cache`, specs/013 R6): khóa `list` và `readQueue`
/// (id đã mở khi mất mạng, chờ gửi lên máy chủ). Đăng xuất thì xóa hết.
class AnnouncementsCache {
  AnnouncementsCache(this.box, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Box<dynamic> box;
  final DateTime Function() _now;

  Future<void> putList(Map<String, dynamic> json) =>
      box.put('list', {'items': json['items'], 'fetchedAt': _now().toUtc().toIso8601String()});

  CachedAnnouncements? list() {
    final raw = box.get('list');
    if (raw is! Map) return null;
    return CachedAnnouncements([
      for (final item in raw['items'] as List) CourierAnnouncement.fromJson(Map<String, dynamic>.from(item as Map)),
    ], DateTime.parse(raw['fetchedAt'] as String));
  }

  Set<String> get readQueue => {...((box.get('readQueue') as List?) ?? const []).cast<String>()};

  Future<void> addRead(String id) => box.put('readQueue', {...readQueue, id}.toList());

  Future<void> removeRead(String id) => box.put('readQueue', (readQueue..remove(id)).toList());

  Future<void> clear() => box.clear();
}
