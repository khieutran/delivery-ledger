import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/announcements/data/announcement_models.dart';

/// JSON thật của `GET /me/announcements` (specs/013-company-info/contracts/api.md).
Map<String, dynamic> announcementJson({
  String id = 'a1',
  String title = 'Từ 20/11 nhận hàng lúc 7:00',
  String? editedAt,
  bool read = false,
  String createdAt = '2026-11-14T01:30:00.000Z',
}) => {
  'id': id,
  'title': title,
  'body': 'Từ thứ Năm 20/11, kho mở cửa lúc 7:00 thay vì 7:30. Anh chị nhận hàng trước 7:30 để kịp đơn sáng.',
  'createdAt': createdAt,
  'editedAt': editedAt,
  'read': read,
};

Map<String, dynamic> listJson(List<Map<String, dynamic>> items) => {
  'items': items,
  'unreadCount': items.where((item) => item['read'] != true).length,
};

void main() {
  test('đọc đúng JSON thật của máy chủ', () {
    final item = CourierAnnouncement.fromJson(announcementJson(editedAt: '2026-11-15T02:00:00.000Z', read: true));
    expect(item.id, 'a1');
    expect(item.title, 'Từ 20/11 nhận hàng lúc 7:00');
    expect(item.createdAt, DateTime.utc(2026, 11, 14, 1, 30));
    expect(item.editedAt, DateTime.utc(2026, 11, 15, 2));
    expect(item.read, isTrue);
  });

  test('đọc lại được từ bản lưu (Map không kiểu của Hive)', () {
    final stored = <dynamic, dynamic>{...CourierAnnouncement.fromJson(announcementJson()).toJson()};
    final item = CourierAnnouncement.fromJson(Map<String, dynamic>.from(stored));
    expect(item.editedAt, isNull);
    expect(item.read, isFalse);
  });
}
