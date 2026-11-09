import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:so_giao_hang/features/assigned_orders/data/location_tracker.dart';
import 'package:so_giao_hang/features/assigned_orders/data/photo_taker.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Bản giả dùng chung cho test chạy đơn: luồng vị trí, máy ảnh, API ghi lại các lần gọi.
class FakeTracker implements LocationTracker {
  bool granted = true;
  StreamController<LocationFix>? fixes;
  String? title, text;
  int stops = 0;

  bool get running => fixes != null;

  @override
  Future<bool> ensureAccess() async => granted;

  @override
  Stream<LocationFix> start({required String title, required String text}) {
    this.title = title;
    this.text = text;
    fixes = StreamController<LocationFix>();
    return fixes!.stream;
  }

  @override
  Future<void> stop() async {
    stops++;
    // Không chờ close(): luồng đã hủy đăng ký thì close() có thể không xong trên đồng hồ giả.
    unawaited(fixes?.close());
    fixes = null;
  }

  @override
  Future<LocationFix?> current() async => null;

  /// Phát điểm cách gốc [meters] mét về phía bắc.
  Future<void> emit(double meters, DateTime at) async {
    fixes!.add(LocationFix(lat: 10.77 + meters / 111195, lng: 106.7, accuracy: 5, time: at));
    // Chỉ chờ microtask, không dùng hẹn giờ: test widget chạy trên đồng hồ giả.
    for (var i = 0; i < 5; i++) {
      await Future<void>.microtask(() {});
    }
  }
}

class FakeCamera implements PhotoTaker {
  TakenPhoto? next;
  Object? error;

  @override
  Future<TakenPhoto?> take() async {
    if (error != null) throw error!;
    return next;
  }
}

class RecordingApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = false;
  final calls = <String>[];
  final bodies = <String, Object?>{};

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (offline) throw const ConnectionException();
    calls.add('$method $path');
    bodies['$method $path'] = body;
    return <String, dynamic>{};
  }
}


/// Ảnh JPEG thật 8×8 điểm (ảnh màu trơn tự tạo), để widget giải mã được.
final Uint8List tinyJpeg = base64Decode(
  '/9j/4AAQSkZJRgABAQAASABIAAD/4QBqRXhpZgAATU0AKgAAAAgAAgExAAIAAAARAAAAJodpAAQAAAABAAAAOAAAAABBZG9iZSBJ'
  'bWFnZVJlYWR5AAAAA6ABAAMAAAABAAEAAKACAAQAAAABAAAACKADAAQAAAABAAAACAAAAAD/7QA4UGhvdG9zaG9wIDMuMAA4QklN'
  'BAQAAAAAAAA4QklNBCUAAAAAABDUHYzZjwCyBOmACZjs+EJ+/8AAEQgACAAIAwEiAAIRAQMRAf/EAB8AAAEFAQEBAQEBAAAAAAAA'
  'AAABAgMEBQYHCAkKC//EALUQAAIBAwMCBAMFBQQEAAABfQECAwAEEQUSITFBBhNRYQcicRQygZGhCCNCscEVUtHwJDNicoIJChYX'
  'GBkaJSYnKCkqNDU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6g4SFhoeIiYqSk5SVlpeYmZqio6Slpqeoqaqy'
  's7S1tre4ubrCw8TFxsfIycrS09TV1tfY2drh4uPk5ebn6Onq8fLz9PX29/j5+v/EAB8BAAMBAQEBAQEBAQEAAAAAAAABAgMEBQYH'
  'CAkKC//EALURAAIBAgQEAwQHBQQEAAECdwABAgMRBAUhMQYSQVEHYXETIjKBCBRCkaGxwQkjM1LwFWJy0QoWJDThJfEXGBkaJico'
  'KSo1Njc4OTpDREVGR0hJSlNUVVZXWFlaY2RlZmdoaWpzdHV2d3h5eoKDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5'
  'usLDxMXGx8jJytLT1NXW19jZ2uLj5OXm5+jp6vLz9PX29/j5+v/bAEMACQkJCQkJEAkJEBYQEBAWHhYWFhYeJh4eHh4eJi4mJiYm'
  'JiYuLi4uLi4uLjc3Nzc3N0BAQEBASEhISEhISEhISP/bAEMBCwwMEhESHxERH0szKjNLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tL'
  'S0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS//dAAQAAf/aAAwDAQACEQMRAD8A9Zlmkj1SKKYEq4OwgHaMeuP4j78elbFZ15/x8W3+'
  '+f5Vo1rLVIxirN+p/9k=',
);
