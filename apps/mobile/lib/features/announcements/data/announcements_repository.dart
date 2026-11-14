import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Gọi hai API thông báo của nhân viên; trả nguyên JSON để còn lưu bản offline.
class AnnouncementsRepository {
  AnnouncementsRepository({required this.api, required this.token});

  final ApiClient api;
  final String? Function() token;

  Future<Map<String, dynamic>> list() async =>
      Map<String, dynamic>.from(await api.request('GET', '/me/announcements', token: token()) as Map);

  /// Đánh dấu đã đọc theo tài khoản; gọi lặp không lỗi.
  Future<void> markRead(String id) =>
      api.request('POST', '/me/announcements/${Uri.encodeComponent(id)}/read', token: token());
}
