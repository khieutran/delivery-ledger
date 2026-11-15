import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/schedule/data/schedule_models.dart';

/// JSON thật của `GET /me/schedule` (specs/014-work-schedule/contracts/api.md).
/// Ngày `lockedDays` đầu tiên đã khóa; ngày 18/11 có đơn ca chiều.
Map<String, dynamic> weekJson({
  String weekStart = '2026-11-16',
  String? submittedAt = '2026-11-14T13:30:00.000Z',
  String? version = '2026-11-14T13:30:00.000Z',
  int lockedDays = 0,
  List<List<bool>>? shifts,
}) {
  final start = DateTime.parse(weekStart);
  return {
    'weekStart': weekStart,
    'submittedAt': submittedAt,
    'version': version,
    'serverTime': '2026-11-15T02:00:00.000Z',
    'days': [
      for (var i = 0; i < 7; i++)
        {
          'date': start.add(Duration(days: i)).toIso8601String().substring(0, 10),
          'morning': shifts?[i][0] ?? (i == 0 || i == 1),
          'afternoon': shifts?[i][1] ?? (i == 0 || i == 2),
          'note': i == 1 ? 'Chiều đi khám' : '',
          'lockedAt': start.add(Duration(days: i - 1, hours: 5)).toUtc().toIso8601String(),
          'locked': i < lockedDays,
          'orders': {
            'morning': <String>[],
            'afternoon': i == 2 ? ['DH000160'] : <String>[],
          },
        },
    ],
  };
}

void main() {
  test('WeekSchedule đọc đúng JSON thật của máy chủ', () {
    final week = WeekSchedule.fromJson(weekJson(lockedDays: 1));
    expect(week.weekStart, '2026-11-16');
    expect(week.submittedAt, DateTime.utc(2026, 11, 14, 13, 30));
    expect(week.version, '2026-11-14T13:30:00.000Z');
    expect(week.days, hasLength(7));
    expect(week.days[0].locked, isTrue);
    expect(week.days[1].note, 'Chiều đi khám');
    expect(week.days[2].afternoonOrders, ['DH000160']);
    expect(week.days[2].morningOrders, isEmpty);
    expect(week.shiftCount, 4);
  });

  test('chưa đăng ký: submittedAt và version null', () {
    final week = WeekSchedule.fromJson(weekJson(submittedAt: null, version: null));
    expect(week.submittedAt, isNull);
    expect(week.version, isNull);
  });

  test('đọc lại được từ bản lưu (Map không kiểu của Hive)', () {
    final stored = <dynamic, dynamic>{...weekJson()};
    final week = WeekSchedule.fromJson(Map<String, dynamic>.from(stored));
    expect(week.days.last.date, '2026-11-22');
  });
}
