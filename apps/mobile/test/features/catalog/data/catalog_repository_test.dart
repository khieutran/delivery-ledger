import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_cache.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'catalog_models_test.dart' show catalogJson, templateJson;

/// Máy chủ giả: trả JSON thật, ảnh là byte; `offline` thì như mất mạng.
class CatalogApi extends HttpApiClient {
  CatalogApi() : super(baseUrl: 'http://localhost:3000');
  bool offline = false;
  final paths = <String>[];
  Map<String, dynamic> template = templateJson();
  Map<String, dynamic> catalog = catalogJson();

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (offline) throw const ConnectionException();
    paths.add(path);
    if (path == '/me/catalog') return catalog;
    if (path.startsWith('/me/templates/missing')) throw const ApiException('NOT_FOUND', 'Không tìm thấy mẫu', 404);
    return template;
  }

  @override
  Future<Uint8List> bytes(String path, {String? token}) async {
    if (offline) throw const ConnectionException();
    paths.add(path);
    return Uint8List.fromList([9, 9]);
  }
}

void main() {
  late Box<dynamic> box;
  late CatalogApi api;
  late CatalogRepository repository;

  setUp(() async {
    box = await Hive.openBox<dynamic>('catalog_repository_test', bytes: Uint8List(0));
    api = CatalogApi();
    repository = CatalogRepository(
      api: api,
      token: () => 't',
      cache: CatalogCache(box, now: () => DateTime.utc(2026, 11, 14, 2, 5)),
    );
  });
  tearDown(() => box.close());

  test('có mạng: tải mẫu và lưu lại; mất mạng: dùng bản lưu kèm giờ tải', () async {
    final online = await repository.template('t1');
    expect(api.paths, ['/me/templates/t1']);
    expect(online.data.name, 'Cúng xe mới');
    expect(online.offlineAt, isNull);

    api.offline = true;
    final offline = await repository.template('t1');
    expect(offline.data.photoIds, ['ph1', 'ph2', 'ph3']);
    expect(offline.offlineAt, DateTime.utc(2026, 11, 14, 2, 5));
  });

  test('mất mạng và chưa có bản lưu thì báo mất mạng', () async {
    api.offline = true;
    await expectLater(repository.template('t1'), throwsA(isA<ConnectionException>()));
  });

  test('mẫu không có thì báo lỗi của máy chủ, không dùng bản lưu', () async {
    await expectLater(repository.template('missing'), throwsA(isA<ApiException>()));
  });

  test('ảnh: tải một lần rồi lấy từ bản lưu; mất mạng và chưa lưu thì null', () async {
    expect(await repository.photo('ph1'), [9, 9]);
    expect(await repository.photo('ph1'), [9, 9]);
    expect(api.paths, ['/template-photos/ph1']);

    api.offline = true;
    expect(await repository.photo('ph1'), [9, 9]);
    expect(await repository.photo('ph2'), isNull);
  });

  test('danh mục: có mạng tải và lưu; mất mạng dùng bản lưu kèm giờ; chưa có bản lưu thì báo mất mạng', () async {
    api.offline = true;
    await expectLater(repository.catalog(), throwsA(isA<ConnectionException>()));
    api.offline = false;
    final online = await repository.catalog();
    expect(online.data.packages, hasLength(3));
    expect(online.offlineAt, isNull);
    api.offline = true;
    final offline = await repository.catalog();
    expect(offline.data.company.name, 'Công ty Mẫu');
    expect(offline.offlineAt, DateTime.utc(2026, 11, 14, 2, 5));
  });
}
