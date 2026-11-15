import 'dart:typed_data';

import 'package:hive/hive.dart';

/// Một bản đã tải gần nhất và giờ tải.
class CachedCatalog {
  const CachedCatalog(this.json, this.fetchedAt);

  final Map<String, dynamic> json;
  final DateTime fetchedAt;
}

/// Bản lưu tra cứu (box `catalog_cache`, specs/013 R6): khóa `catalog`, `template:<id>` và `photo:<id>`.
/// Xem được khi mất mạng; đăng xuất thì xóa hết.
class CatalogCache {
  CatalogCache(this.box, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Box<dynamic> box;
  final DateTime Function() _now;

  Future<void> putCatalog(Map<String, dynamic> json) =>
      box.put('catalog', {'json': json, 'fetchedAt': _now().toUtc().toIso8601String()});

  CachedCatalog? catalog() => _read('catalog');

  Future<void> putTemplate(Map<String, dynamic> json) =>
      box.put('template:${json['id']}', {'json': json, 'fetchedAt': _now().toUtc().toIso8601String()});

  CachedCatalog? template(String id) => _read('template:$id');

  Future<void> putPhoto(String id, Uint8List bytes) => box.put('photo:$id', bytes);

  Uint8List? photo(String id) {
    final raw = box.get('photo:$id');
    return raw is Uint8List ? raw : (raw is List ? Uint8List.fromList(raw.cast<int>()) : null);
  }

  CachedCatalog? _read(String key) {
    final raw = box.get(key);
    if (raw is! Map) return null;
    return CachedCatalog(Map<String, dynamic>.from(raw['json'] as Map), DateTime.parse(raw['fetchedAt'] as String));
  }

  Future<void> clear() => box.clear();
}
