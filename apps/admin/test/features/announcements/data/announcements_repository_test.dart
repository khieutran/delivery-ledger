import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/announcements/data/announcements_repository.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Máy chủ giả trả đúng JSON như specs/013-company-info/contracts/api.md.
class _Api implements ApiClient {
  @override
  void Function()? onUnauthorized;
  final sent = <(String, String, Object?)>[];
  Object? reply;

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    sent.add((method, path, body));
    return reply;
  }
}

Map<String, dynamic> announcementJson({String id = 'a1', String? editedAt}) => {
  'id': id,
  'title': 'Từ 20/11 nhận hàng lúc 7:00',
  'body': 'Kho mở cửa lúc 7:00 thay vì 7:30.',
  'createdAt': '2026-11-14T01:30:00.000Z',
  'editedAt': editedAt,
};

void main() {
  late _Api api;
  late AnnouncementsRepository repository;

  setUp(() {
    api = _Api();
    repository = AnnouncementsRepository(api: api, token: () => 't');
  });

  test('đọc danh sách từ JSON thật', () async {
    api.reply = [announcementJson(editedAt: '2026-11-14T03:00:00.000Z'), announcementJson(id: 'a2')];
    final list = await repository.list();
    expect(api.sent.single, ('GET', '/announcements', null));
    expect(list.first.title, 'Từ 20/11 nhận hàng lúc 7:00');
    expect(list.first.createdAt, DateTime.utc(2026, 11, 14, 1, 30));
    expect(list.first.editedAt, DateTime.utc(2026, 11, 14, 3));
    expect(list.last.editedAt, isNull);
  });

  test('đăng, sửa, gỡ gọi đúng route', () async {
    api.reply = announcementJson();
    final created = await repository.create('Tiêu đề', 'Nội dung');
    expect(created.id, 'a1');
    await repository.update('a1', title: 'Tiêu đề mới', body: 'Nội dung mới');
    api.reply = null;
    await repository.remove('a1');
    expect([for (final call in api.sent) '${call.$1} ${call.$2}'], [
      'POST /announcements',
      'PATCH /announcements/a1',
      'DELETE /announcements/a1',
    ]);
    expect(api.sent[0].$3, {'title': 'Tiêu đề', 'body': 'Nội dung'});
    expect(api.sent[1].$3, {'title': 'Tiêu đề mới', 'body': 'Nội dung mới'});
    expect(api.sent[2].$3, isNull);
  });
}
