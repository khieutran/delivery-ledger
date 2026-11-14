import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_cache.dart';

import 'catalog_models_test.dart' show catalogJson, templateJson;

void main() {
  late Box<dynamic> box;

  setUp(() async {
    box = await Hive.openBox<dynamic>('catalog_cache_test', bytes: Uint8List(0));
  });
  tearDown(() => box.close());

  test('lưu, đọc mẫu theo template:<id> kèm giờ tải; ảnh theo photo:<id>; xóa hết khi đăng xuất', () async {
    final cache = CatalogCache(box, now: () => DateTime.utc(2026, 11, 14, 2, 5));
    expect(cache.template('t1'), isNull);
    expect(cache.photo('ph1'), isNull);

    await cache.putTemplate(templateJson());
    await cache.putPhoto('ph1', Uint8List.fromList([1, 2, 3]));
    expect(box.containsKey('template:t1'), isTrue);
    expect(box.containsKey('photo:ph1'), isTrue);

    final saved = cache.template('t1')!;
    expect(saved.json['name'], 'Cúng xe mới');
    expect(saved.fetchedAt, DateTime.utc(2026, 11, 14, 2, 5));
    expect(cache.photo('ph1'), [1, 2, 3]);

    await cache.clear();
    expect(cache.template('t1'), isNull);
    expect(cache.photo('ph1'), isNull);
  });

  test('lưu danh mục theo khóa catalog kèm giờ tải', () async {
    final cache = CatalogCache(box, now: () => DateTime.utc(2026, 11, 14, 2, 5));
    expect(cache.catalog(), isNull);
    await cache.putCatalog(catalogJson());
    expect(cache.catalog()!.json['company'], isA<Map<dynamic, dynamic>>());
    expect(cache.catalog()!.fetchedAt, DateTime.utc(2026, 11, 14, 2, 5));
  });
}
