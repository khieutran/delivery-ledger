import 'package:flutter/foundation.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/announcement_models.dart';
import '../../data/announcements_cache.dart';
import '../../data/announcements_repository.dart';

/// Thông báo công ty của nhân viên: số chưa đọc, đọc được khi mất mạng (specs/013 US3).
///
/// Mở một thông báo khi mất mạng thì đánh dấu đã đọc ngay trên máy và xếp vào `readQueue`;
/// lần tải sau có mạng gửi hàng đợi lên máy chủ.
class AnnouncementsController extends ChangeNotifier {
  AnnouncementsController({required this.repository, required this.cache});

  final AnnouncementsRepository repository;
  final AnnouncementsCache cache;

  List<CourierAnnouncement> _items = const [];
  DateTime? _offlineAt;
  Object? _error;
  bool _loading = false;

  /// Mới nhất trước; đã đọc tính cả các id còn chờ gửi.
  List<CourierAnnouncement> get items {
    final queued = cache.readQueue;
    return [for (final item in _items) queued.contains(item.id) ? item.copyWith(read: true) : item];
  }

  int get unreadCount => items.where((item) => !item.read).length;

  /// Giờ của bản lưu khi đang mất mạng; null là vừa tải từ máy chủ.
  DateTime? get offlineAt => _offlineAt;

  /// Lỗi khi không có gì để hiện (mất mạng và chưa từng tải).
  Object? get error => _error;
  bool get loading => _loading;

  CourierAnnouncement? find(String id) => items.where((item) => item.id == id).firstOrNull;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      await _flush();
      final json = await repository.list();
      await cache.putList(json);
      _items = cache.list()!.items;
      _offlineAt = null;
      _error = null;
    } on ConnectionException catch (error) {
      final saved = cache.list();
      if (saved == null) {
        _error = error;
      } else {
        _items = saved.items;
        _offlineAt = saved.fetchedAt;
        _error = null;
      }
    } on Exception catch (error) {
      if (cache.list() == null) _error = error;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Đánh dấu đã đọc: trên máy ngay, rồi gửi lên máy chủ nếu có mạng.
  Future<void> markRead(String id) async {
    final item = find(id);
    if (item != null && item.read) return;
    await cache.addRead(id);
    notifyListeners();
    await _send(id);
  }

  Future<void> _flush() async {
    for (final id in cache.readQueue) {
      if (!await _send(id)) return;
    }
  }

  /// Gửi một id; false khi mất mạng (giữ trong hàng đợi).
  Future<bool> _send(String id) async {
    try {
      await repository.markRead(id);
    } on ConnectionException {
      return false;
    } on ApiException {
      // Thông báo đã gỡ (404): không còn gì để đánh dấu.
    }
    await cache.removeRead(id);
    _items = [for (final item in _items) item.id == id ? item.copyWith(read: true) : item];
    return true;
  }

  Future<void> clear() async {
    await cache.clear();
    _items = const [];
    _offlineAt = null;
    _error = null;
    notifyListeners();
  }
}
