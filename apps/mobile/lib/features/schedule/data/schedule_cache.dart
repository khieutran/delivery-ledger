import 'package:hive/hive.dart';

import 'schedule_models.dart';

/// Một tuần đã tải gần nhất và giờ tải.
class CachedWeek {
  const CachedWeek(this.week, this.fetchedAt);

  final WeekSchedule week;
  final DateTime fetchedAt;
}

/// Bản lưu lịch làm việc (box `schedule_cache`, specs/014): khóa `week:<thứ Hai>` và `next`
/// (tuần mặc định, để mở được khi mất mạng). Đăng xuất thì xóa hết.
class ScheduleCache {
  ScheduleCache(this.box, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Box<dynamic> box;
  final DateTime Function() _now;

  Future<void> put(Map<String, dynamic> json) =>
      box.put('week:${json['weekStart']}', {'json': json, 'fetchedAt': _now().toUtc().toIso8601String()});

  CachedWeek? week(String weekStart) {
    final raw = box.get('week:$weekStart');
    if (raw is! Map) return null;
    return CachedWeek(
      WeekSchedule.fromJson(Map<String, dynamic>.from(raw['json'] as Map)),
      DateTime.parse(raw['fetchedAt'] as String),
    );
  }

  String? get nextWeekStart => box.get('next') as String?;

  Future<void> rememberNextWeek(String weekStart) => box.put('next', weekStart);

  Future<void> clear() => box.clear();
}
