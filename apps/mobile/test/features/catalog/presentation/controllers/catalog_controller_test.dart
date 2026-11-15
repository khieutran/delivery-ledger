import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_cache.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang/features/catalog/presentation/controllers/catalog_controller.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/catalog_repository_test.dart' show CatalogApi;

void main() {
  late Box<dynamic> box;
  late CatalogApi api;
  late CatalogController controller;

  setUp(() async {
    box = await Hive.openBox<dynamic>('catalog_controller_test', bytes: Uint8List(0));
    api = CatalogApi();
    controller = CatalogController(
      CatalogRepository(
        api: api,
        token: () => 't',
        cache: CatalogCache(box, now: () => DateTime.utc(2026, 11, 14, 2, 5)),
      ),
    );
  });
  tearDown(() async {
    controller.dispose();
    await box.close();
  });

  test('tải danh mục; mất mạng dùng bản lưu kèm giờ', () async {
    await controller.load();
    expect(controller.info!.packages, hasLength(3));
    expect(controller.offlineAt, isNull);
    api.offline = true;
    await controller.load();
    expect(controller.info!.templates, hasLength(3));
    expect(controller.offlineAt, DateTime.utc(2026, 11, 14, 2, 5));
    expect(controller.error, isNull);
  });

  test('mất mạng và chưa có bản lưu thì báo lỗi', () async {
    api.offline = true;
    await controller.load();
    expect(controller.info, isNull);
    expect(controller.error, isA<ConnectionException>());
  });

  test('tìm gói theo id', () async {
    await controller.load();
    expect(controller.package('p2')!.name, 'Gói Xe');
    expect(controller.package('khong-co'), isNull);
  });
}
