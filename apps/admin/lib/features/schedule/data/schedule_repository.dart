import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Một ngày trong lịch của một nhân viên (specs/014).
class CourierDay {
  const CourierDay({
    required this.date,
    required this.morning,
    required this.afternoon,
    required this.note,
    required this.morningOrders,
    required this.afternoonOrders,
  });

  factory CourierDay.fromJson(Map<String, dynamic> json) {
    final orders = (json['orders'] as Map<String, dynamic>?) ?? const {};
    return CourierDay(
      date: json['date'] as String,
      morning: json['morning'] as bool,
      afternoon: json['afternoon'] as bool,
      note: json['note'] as String? ?? '',
      morningOrders: ((orders['morning'] as List?) ?? const []).cast<String>(),
      afternoonOrders: ((orders['afternoon'] as List?) ?? const []).cast<String>(),
    );
  }

  final String date;
  final bool morning;
  final bool afternoon;
  final String note;
  final List<String> morningOrders;
  final List<String> afternoonOrders;

  bool get off => !morning && !afternoon;
}

/// Lịch một tuần của một nhân viên; `submittedAt` null là chưa đăng ký.
class CourierWeek {
  const CourierWeek({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.submittedAt,
    required this.days,
  });

  factory CourierWeek.fromJson(Map<String, dynamic> json) => CourierWeek(
    id: json['id'] as String,
    fullName: json['fullName'] as String,
    phone: json['phone'] as String? ?? '',
    submittedAt: json['submittedAt'] == null ? null : DateTime.parse(json['submittedAt'] as String),
    days: [for (final day in json['days'] as List) CourierDay.fromJson(day as Map<String, dynamic>)],
  );

  final String id;
  final String fullName;
  final String phone;
  final DateTime? submittedAt;
  final List<CourierDay> days;

  bool get registered => submittedAt != null;
}

class DayTotal {
  const DayTotal({required this.date, required this.morning, required this.afternoon});

  factory DayTotal.fromJson(Map<String, dynamic> json) =>
      DayTotal(date: json['date'] as String, morning: json['morning'] as int, afternoon: json['afternoon'] as int);

  final String date;
  final int morning;
  final int afternoon;
}

/// Lịch tuần của mọi nhân viên đang hoạt động (`GET /schedules`).
class ManagerWeek {
  const ManagerWeek({required this.weekStart, required this.couriers, required this.totals});

  factory ManagerWeek.fromJson(Map<String, dynamic> json) => ManagerWeek(
    weekStart: json['weekStart'] as String,
    couriers: [for (final row in json['couriers'] as List) CourierWeek.fromJson(row as Map<String, dynamic>)],
    totals: [for (final row in json['totals'] as List) DayTotal.fromJson(row as Map<String, dynamic>)],
  );

  final String weekStart;
  final List<CourierWeek> couriers;
  final List<DayTotal> totals;
}

/// Xem và sửa lịch làm việc của nhân viên; quản lý sửa thì máy chủ báo nhân viên.
class ScheduleRepository {
  ScheduleRepository({required ApiClient api, required String? Function() token}) : _api = api, _token = token;

  final ApiClient _api;
  final String? Function() _token;

  Future<ManagerWeek> _week(String method, String path, [Object? body]) async =>
      ManagerWeek.fromJson(await _api.request(method, path, token: _token(), body: body) as Map<String, dynamic>);

  Future<ManagerWeek> week(String weekStart) => _week('GET', '/schedules?week=$weekStart');

  Future<ManagerWeek> saveDay(
    String userId,
    String date, {
    required bool morning,
    required bool afternoon,
    required String note,
  }) => _week('PUT', '/schedules/$userId/days/$date', {'morning': morning, 'afternoon': afternoon, 'note': note});

  /// "Điền nhanh": đủ hai ca cả tuần, giữ ghi chú.
  Future<ManagerWeek> fill(String userId, String weekStart) =>
      _week('POST', '/schedules/$userId/fill', {'weekStart': weekStart});
}
