import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/catalog/data/catalog_repository.dart';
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

void main() {
  late _Api api;
  late CatalogRepository repository;

  setUp(() {
    api = _Api();
    repository = CatalogRepository(api: api, token: () => 't');
  });

  test('gói đọc hàng chuẩn từ JSON thật của máy chủ', () async {
    api.reply = [
      {
        'id': 'p1',
        'name': 'Gói 1',
        'priceVnd': 1000000,
        'isActive': true,
        'sortOrder': 0,
        'items': [
          {'name': 'Trái cây', 'unit': 'mâm', 'quantity': 1, 'note': '5 loại theo mùa'},
        ],
      },
    ];
    final packages = await repository.packagesList();
    expect(packages.single.items.single.name, 'Trái cây');
    expect(packages.single.items.single.note, '5 loại theo mùa');
  });

  test('mẫu không còn hàng hóa', () async {
    api.reply = [
      {'id': 't1', 'name': 'Cúng xe mới', 'isActive': true, 'steps': <String>[], 'photos': <Object>[]},
    ];
    final templates = await repository.templatesList();
    expect(templates.single.name, 'Cúng xe mới');
  });

  test('tạo, sửa gói gửi kèm hàng chuẩn; mẫu không gửi items', () async {
    const items = [CatalogItem(name: 'Trái cây', unit: 'mâm', quantity: 2)];
    await repository.createPackage('Gói Mới', 1000000, items: items);
    await repository.updatePackage('p1', name: 'Gói 1', items: items);
    await repository.createTemplate('Mẫu Mới');
    await repository.updateTemplate('t1', name: 'Mẫu Sửa');
    expect(api.sent[0].$3, {
      'name': 'Gói Mới',
      'priceVnd': 1000000,
      'items': [
        {'name': 'Trái cây', 'unit': 'mâm', 'quantity': 2, 'note': ''},
      ],
    });
    expect((api.sent[1].$3! as Map)['items'], hasLength(1));
    expect((api.sent[2].$3! as Map).containsKey('items'), isFalse);
    expect((api.sent[3].$3! as Map).containsKey('items'), isFalse);
  });
}
