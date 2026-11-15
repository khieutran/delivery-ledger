import 'dart:typed_data';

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

/// Tải ảnh lên đi qua [HttpApiClient.upload]: ghi lại thay vì gửi thật.
class _HttpApi extends HttpApiClient {
  _HttpApi() : super(baseUrl: 'http://localhost:3000');
  final uploads = <(String, int, String, String?)>[];
  final fetched = <String>[];

  @override
  Future<dynamic> upload(String path, Uint8List bytes, String contentType, {String? token}) async {
    uploads.add((path, bytes.length, contentType, token));
    return {'id': 'ph9', 'contentType': contentType, 'sizeBytes': bytes.length};
  }

  @override
  Future<Uint8List> bytes(String path, {String? token}) async {
    fetched.add(path);
    return Uint8List.fromList([1, 2, 3]);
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
    expect(templates.single.steps, isEmpty);
    expect(templates.single.photos, isEmpty);
  });

  test('mẫu đọc các bước và ảnh từ JSON thật', () async {
    api.reply = [
      {
        'id': 't1',
        'name': 'Cúng xe mới',
        'isActive': true,
        'steps': ['Trải khăn đỏ lên bàn', 'Mâm trái cây ở giữa'],
        'photos': [
          {'id': 'ph1', 'contentType': 'image/jpeg', 'sizeBytes': 412345},
          {'id': 'ph2', 'contentType': 'image/png', 'sizeBytes': 2048},
        ],
      },
    ];
    final template = (await repository.templatesList()).single;
    expect(template.steps, ['Trải khăn đỏ lên bàn', 'Mâm trái cây ở giữa']);
    expect(template.photos.map((photo) => photo.id), ['ph1', 'ph2']);
    expect(template.photos.last.contentType, 'image/png');
    expect(template.photos.first.sizeBytes, 412345);
  });

  test('gửi các bước và thứ tự ảnh khi tạo, sửa mẫu', () async {
    await repository.createTemplate('Mẫu Mới', steps: ['Bước một']);
    await repository.updateTemplate('t1', steps: ['A', 'B'], photoOrder: ['ph2', 'ph1']);
    expect(api.sent[0].$3, {
      'name': 'Mẫu Mới',
      'steps': ['Bước một'],
    });
    expect((api.sent[1].$1, api.sent[1].$2), ('PATCH', '/templates/t1'));
    expect(api.sent[1].$3, {
      'steps': ['A', 'B'],
      'photoOrder': ['ph2', 'ph1'],
    });
  });

  test('tải ảnh lên bằng upload đúng kiểu, xóa ảnh, lấy ảnh', () async {
    final http = _HttpApi();
    final photos = CatalogRepository(api: http, token: () => 'fake-session');
    final uploaded = await photos.uploadPhoto('t1', Uint8List(10), 'image/png');
    expect(http.uploads.single, ('/templates/t1/photos', 10, 'image/png', 'fake-session'));
    expect(uploaded.id, 'ph9');
    expect(uploaded.sizeBytes, 10);

    expect(await photos.photoBytes('ph1'), [1, 2, 3]);
    expect(http.fetched.single, '/template-photos/ph1');

    await repository.deletePhoto('t1', 'ph1');
    expect(api.sent.last, ('DELETE', '/templates/t1/photos/ph1', null));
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
