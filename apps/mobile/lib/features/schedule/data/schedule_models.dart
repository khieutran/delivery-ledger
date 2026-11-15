/// Một ngày trong lịch làm việc (`GET /me/schedule`, specs/014).
class ScheduleDay {
  const ScheduleDay({
    required this.date,
    required this.morning,
    required this.afternoon,
    required this.note,
    required this.lockedAt,
    required this.locked,
    required this.morningOrders,
    required this.afternoonOrders,
  });

  factory ScheduleDay.fromJson(Map<String, dynamic> json) {
    final orders = Map<String, dynamic>.from((json['orders'] as Map?) ?? const {});
    return ScheduleDay(
      date: json['date'] as String,
      morning: json['morning'] as bool,
      afternoon: json['afternoon'] as bool,
      note: json['note'] as String? ?? '',
      lockedAt: DateTime.parse(json['lockedAt'] as String),
      locked: json['locked'] as bool? ?? false,
      morningOrders: ((orders['morning'] as List?) ?? const []).cast<String>(),
      afternoonOrders: ((orders['afternoon'] as List?) ?? const []).cast<String>(),
    );
  }

  /// Ngày dạng YYYY-MM-DD.
  final String date;
  final bool morning;
  final bool afternoon;
  final String note;

  /// Lúc ngày này khóa với nhân viên (12:00 hôm trước, giờ Việt Nam).
  final DateTime lockedAt;
  final bool locked;

  /// Mã đơn đang giữ ở từng ca; đơn không giờ nằm ở cả hai ca.
  final List<String> morningOrders;
  final List<String> afternoonOrders;

  ScheduleDay copyWith({bool? morning, bool? afternoon, String? note}) => ScheduleDay(
    date: date,
    morning: morning ?? this.morning,
    afternoon: afternoon ?? this.afternoon,
    note: note ?? this.note,
    lockedAt: lockedAt,
    locked: locked,
    morningOrders: morningOrders,
    afternoonOrders: afternoonOrders,
  );

  Map<String, dynamic> toInput() => {'date': date, 'morning': morning, 'afternoon': afternoon, 'note': note};
}

/// Lịch một tuần của nhân viên.
class WeekSchedule {
  const WeekSchedule({required this.weekStart, required this.submittedAt, required this.version, required this.days});

  factory WeekSchedule.fromJson(Map<String, dynamic> json) => WeekSchedule(
    weekStart: json['weekStart'] as String,
    submittedAt: json['submittedAt'] == null ? null : DateTime.parse(json['submittedAt'] as String),
    version: json['version'] as String?,
    days: [for (final day in json['days'] as List) ScheduleDay.fromJson(Map<String, dynamic>.from(day as Map))],
  );

  /// Thứ Hai của tuần, YYYY-MM-DD.
  final String weekStart;

  /// Null là chưa đăng ký.
  final DateTime? submittedAt;

  /// Phiên bản để máy chủ biết lịch có bị sửa sau lần tải này không (research R13).
  final String? version;
  final List<ScheduleDay> days;

  int get shiftCount => days.fold(0, (sum, day) => sum + (day.morning ? 1 : 0) + (day.afternoon ? 1 : 0));

  WeekSchedule withDays(List<ScheduleDay> days) =>
      WeekSchedule(weekStart: weekStart, submittedAt: submittedAt, version: version, days: days);
}
