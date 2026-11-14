import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_models.dart';

/// JSON thật của `GET /me/templates/:id` (specs/013-company-info/contracts/api.md).
Map<String, dynamic> templateJson({
  String id = 't1',
  List<String> steps = const ['Trải khăn đỏ lên bàn', 'Mâm trái cây ở giữa', 'Thắp nhang'],
  List<String> photoIds = const ['ph1', 'ph2', 'ph3'],
  bool isActive = true,
}) => {'id': id, 'name': 'Cúng xe mới', 'steps': steps, 'photoIds': photoIds, 'isActive': isActive};

void main() {
  test('TemplateInfo đọc đúng JSON thật của máy chủ', () {
    final info = TemplateInfo.fromJson(templateJson(isActive: false));
    expect(info.id, 't1');
    expect(info.name, 'Cúng xe mới');
    expect(info.steps, hasLength(3));
    expect(info.photoIds, ['ph1', 'ph2', 'ph3']);
    expect(info.isActive, isFalse);
    expect(info.isEmpty, isFalse);
  });

  test('mẫu không có ảnh và bước nào', () {
    final info = TemplateInfo.fromJson(templateJson(steps: const [], photoIds: const []));
    expect(info.isEmpty, isTrue);
  });

  test('đọc lại được từ bản lưu (Map không kiểu của Hive)', () {
    final stored = <dynamic, dynamic>{...TemplateInfo.fromJson(templateJson()).toJson()};
    final info = TemplateInfo.fromJson(Map<String, dynamic>.from(stored));
    expect(info.photoIds, ['ph1', 'ph2', 'ph3']);
  });
}
