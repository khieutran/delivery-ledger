import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/schedule/data/schedule_cache.dart';

import 'schedule_models_test.dart' show weekJson;

void main() {
  late Box<dynamic> box;

  setUp(() async {
    box = await Hive.openBox<dynamic>('schedule_cache_test', bytes: Uint8List(0));
  });
  tearDown(() => box.close());

  test('lưu, đọc theo tuần kèm giờ tải; xóa hết khi đăng xuất', () async {
    final cache = ScheduleCache(box, now: () => DateTime.utc(2026, 11, 15, 2, 5));
    expect(cache.week('2026-11-16'), isNull);
    await cache.put(weekJson());
    await cache.put(weekJson(weekStart: '2026-11-09'));
    final saved = cache.week('2026-11-16')!;
    expect(saved.week.days, hasLength(7));
    expect(saved.fetchedAt, DateTime.utc(2026, 11, 15, 2, 5));
    expect(cache.week('2026-11-09')!.week.weekStart, '2026-11-09');
    // Tuần mặc định (tuần sau) nhớ riêng để mở được khi mất mạng.
    expect(cache.nextWeekStart, isNull);
    await cache.rememberNextWeek('2026-11-16');
    expect(cache.nextWeekStart, '2026-11-16');
    await cache.clear();
    expect(cache.week('2026-11-16'), isNull);
  });
}
