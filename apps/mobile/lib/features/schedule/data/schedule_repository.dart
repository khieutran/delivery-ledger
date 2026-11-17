import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'schedule_models.dart';

/// Gọi hai API lịch của nhân viên; trả nguyên JSON để còn lưu bản offline.
class ScheduleRepository {
  ScheduleRepository({required this.api, required this.token});

  final ApiClient api;
  final String? Function() token;

  /// Không truyền tuần thì máy chủ trả tuần kế tiếp.
  Future<Map<String, dynamic>> week([String? weekStart]) async => Map<String, dynamic>.from(
    await api.request('GET', weekStart == null ? '/me/schedule' : '/me/schedule?week=$weekStart', token: token())
        as Map,
  );

  Future<Map<String, dynamic>> save(WeekSchedule week) async => Map<String, dynamic>.from(
    await api.request(
          'PUT',
          '/me/schedule',
          token: token(),
          body: {
            'weekStart': week.weekStart,
            'baseVersion': week.version,
            'days': [for (final day in week.days) day.toInput()],
          },
        )
        as Map,
  );
}
