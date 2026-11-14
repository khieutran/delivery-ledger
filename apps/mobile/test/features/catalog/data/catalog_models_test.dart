import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_models.dart';

/// JSON thật của `GET /me/templates/:id` (specs/013-company-info/contracts/api.md).
Map<String, dynamic> templateJson({
  String id = 't1',
  List<String> steps = const ['Trải khăn đỏ lên bàn', 'Mâm trái cây ở giữa', 'Thắp nhang'],
  List<String> photoIds = const ['ph1', 'ph2', 'ph3'],
  bool isActive = true,
}) => {'id': id, 'name': 'Cúng xe mới', 'steps': steps, 'photoIds': photoIds, 'isActive': isActive};

/// JSON thật của `GET /me/catalog` (specs/013-company-info/contracts/api.md).
Map<String, dynamic> catalogJson({String phone = '0900000100'}) => {
  'packages': [
    {
      'id': 'p1',
      'name': 'Gói 1',
      'priceVnd': 1000000,
      'items': [
        {'name': 'Trái cây', 'unit': 'mâm', 'quantity': 1, 'note': '5 loại theo mùa'},
        {'name': 'Hoa cúng', 'unit': 'bình', 'quantity': 1, 'note': ''},
      ],
    },
    {'id': 'p2', 'name': 'Gói Xe', 'priceVnd': 790000, 'items': <Object>[]},
    {'id': 'p3', 'name': 'Gói Thần tài', 'priceVnd': 1490000, 'items': <Object>[]},
  ],
  'templates': [
    {
      'id': 't1',
      'name': 'Cúng xe mới',
      'steps': ['Trải khăn', 'Bày mâm'],
      'photoIds': ['ph1'],
    },
    {'id': 't2', 'name': 'Đầy tháng bé gái', 'steps': <String>[], 'photoIds': <String>[]},
    {
      'id': 't3',
      'name': 'Nhà mới',
      'steps': ['Bày mâm'],
      'photoIds': <String>[],
    },
  ],
  'company': {'name': 'Công ty Mẫu', 'address': '1 Đường Mẫu, Quận 1', 'phone': phone},
};

void main() {
  test('CatalogInfo đọc đúng JSON thật của máy chủ', () {
    final info = CatalogInfo.fromJson(catalogJson());
    expect(info.packages.map((pkg) => pkg.name), ['Gói 1', 'Gói Xe', 'Gói Thần tài']);
    expect(info.packages.first.priceVnd, 1000000);
    expect(info.packages.first.items.first.note, '5 loại theo mùa');
    expect(info.templates.first.photoIds, ['ph1']);
    expect(info.templates[1].steps, isEmpty);
    expect(info.company.phone, '0900000100');
    expect(info.company.address, '1 Đường Mẫu, Quận 1');
  });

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
