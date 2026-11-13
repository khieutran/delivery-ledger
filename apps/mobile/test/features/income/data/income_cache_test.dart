import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/income/data/income_cache.dart';

void main() {
  late Box<dynamic> box;

  setUp(() async {
    box = await Hive.openBox<dynamic>('income_cache_test', bytes: Uint8List(0));
  });
  tearDown(() => box.close());

  test('lưu và đọc lại theo khóa kèm giờ tải; xóa hết khi đăng xuất', () async {
    final cache = IncomeCache(box, now: () => DateTime.utc(2026, 11, 13, 4));
    expect(cache.get('day:2026-11-13'), isNull);
    await cache.put('day:2026-11-13', {'day': '2026-11-13', 'wageVnd': 1});
    await cache.put('month:2026-11', {'month': '2026-11'});
    await cache.put('shift:current', {'cashVnd': 2000000});
    final saved = cache.get('day:2026-11-13')!;
    expect(saved.json['wageVnd'], 1);
    expect(saved.fetchedAt, DateTime.utc(2026, 11, 13, 4));
    expect(cache.get('shift:current')!.json['cashVnd'], 2000000);
    await cache.clear();
    expect(cache.get('month:2026-11'), isNull);
  });
}
