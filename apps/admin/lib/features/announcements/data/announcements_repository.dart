import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Một thông báo công ty (specs/013 US3).
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.editedAt,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) => Announcement(
    id: json['id'] as String,
    title: json['title'] as String,
    body: json['body'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
    editedAt: json['editedAt'] == null ? null : DateTime.parse(json['editedAt'] as String),
  );

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? editedAt;
}

/// Đăng, sửa, gỡ thông báo; đăng là máy chủ gửi thông báo đẩy cho mọi nhân viên đang hoạt động.
class AnnouncementsRepository {
  AnnouncementsRepository({required ApiClient api, required String? Function() token}) : _api = api, _token = token;

  final ApiClient _api;
  final String? Function() _token;

  Future<dynamic> _call(String method, String path, [Object? body]) =>
      _api.request(method, path, token: _token(), body: body);

  Future<List<Announcement>> list() async {
    final result = await _call('GET', '/announcements') as List<dynamic>;
    return result.map((item) => Announcement.fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<Announcement> create(String title, String body) async => Announcement.fromJson(
    await _call('POST', '/announcements', {'title': title, 'body': body}) as Map<String, dynamic>,
  );

  /// Sửa không gửi thông báo đẩy lần nữa.
  Future<void> update(String id, {String? title, String? body}) =>
      _call('PATCH', '/announcements/$id', {'title': ?title, 'body': ?body});

  Future<void> remove(String id) => _call('DELETE', '/announcements/$id');
}
