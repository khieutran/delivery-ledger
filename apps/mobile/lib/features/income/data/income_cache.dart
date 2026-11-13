import 'package:hive/hive.dart';

/// Một bản đã tải gần nhất và giờ tải.
class CachedJson {
  const CachedJson(this.json, this.fetchedAt);

  final Map<String, dynamic> json;
  final DateTime fetchedAt;
}

/// Bản lưu tab Thu nhập (specs/012 R6): khóa `day:YYYY-MM-DD`, `month:YYYY-MM`, `shift:current`.
class IncomeCache {
  IncomeCache(this.box, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Box<dynamic> box;
  final DateTime Function() _now;

  Future<void> put(String key, Map<String, dynamic> json) =>
      box.put(key, {'json': json, 'fetchedAt': _now().toUtc().toIso8601String()});

  CachedJson? get(String key) {
    final raw = box.get(key);
    if (raw is! Map) return null;
    return CachedJson(Map<String, dynamic>.from(raw['json'] as Map), DateTime.parse(raw['fetchedAt'] as String));
  }

  Future<void> clear() => box.clear();
}
