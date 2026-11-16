import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'orders_repository.dart';

enum ScheduleState { ok, missing, unregistered }

const _shiftNames = {'MORNING': 'ca sáng', 'AFTERNOON': 'ca chiều'};

String _dayMonth(String date) {
  final day = DateTime.parse(date);
  return '${day.day}/${day.month}';
}

/// Lịch của một nhân viên so với các đơn đang chọn (specs/014 US3, `schedule` trong `GET /orders/assignees`).
class AssigneeSchedule {
  const AssigneeSchedule({required this.state, required this.missing});

  factory AssigneeSchedule.fromJson(Map<String, dynamic> json) => AssigneeSchedule(
    state: switch (json['state']) {
      'OK' => ScheduleState.ok,
      'MISSING' => ScheduleState.missing,
      _ => ScheduleState.unregistered,
    },
    missing: [
      for (final item in json['missing'] as List<dynamic>)
        (date: (item as Map<String, dynamic>)['date'] as String, shift: item['shift'] as String),
    ],
  );

  final ScheduleState state;

  /// Các ca (ngày, `MORNING`/`AFTERNOON`/`DAY`) nhân viên chưa đăng ký.
  final List<({String date, String shift})> missing;

  bool get ok => state == ScheduleState.ok;

  /// Lý do không chọn được, null khi có lịch. Ví dụ "Không đăng ký ca chiều 16/11".
  String? get reason {
    if (state == ScheduleState.ok) return null;
    if (state == ScheduleState.unregistered) return 'Sửa lịch ở mục Lịch làm việc để chia';
    final dates = {for (final item in missing) item.date}.toList()..sort();
    final parts = [
      for (final date in dates)
        missing.any((item) => item.date == date && item.shift == 'DAY')
            ? 'không có ca nào ${_dayMonth(date)}'
            : '${[for (final item in missing.where((item) => item.date == date)) _shiftNames[item.shift]].join(', ')} '
                  '${_dayMonth(date)}',
    ];
    final text = parts.join('; ');
    // Ngày đầu là đơn không giờ thì câu đã đủ nghĩa ("không có ca nào …"), chỉ viết hoa chữ đầu.
    return parts.first.startsWith('không') ? '${text[0].toUpperCase()}${text.substring(1)}' : 'Không đăng ký $text';
  }
}

/// Nhân viên có thể nhận đơn, kèm số đơn đang giữ trong các ngày đang xét và lịch so với đơn đang chọn.
class Assignee {
  const Assignee({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.orderCount,
    this.schedule,
  });

  factory Assignee.fromJson(Map<String, dynamic> json) => Assignee(
    id: json['id'] as String,
    fullName: json['fullName'] as String,
    phone: json['phone'] as String,
    orderCount: json['orderCount'] as int,
    schedule: json['schedule'] == null ? null : AssigneeSchedule.fromJson(json['schedule'] as Map<String, dynamic>),
  );

  final String id;
  final String fullName;
  final String phone;
  final int orderCount;

  /// Null khi không hỏi kèm đơn (ví dụ bộ lọc nhân viên ở danh sách đơn).
  final AssigneeSchedule? schedule;

  /// Chọn được trong hộp chia đơn: có lịch đúng ca, hoặc không có thông tin lịch.
  bool get selectable => schedule?.ok ?? true;
}

typedef SkippedOrder = ({String id, String reason});

List<SkippedOrder> _skipped(Object? json) => [
  for (final item in (json as List<dynamic>? ?? const []))
    (id: (item as Map<String, dynamic>)['id'] as String, reason: item['reason'] as String),
];

class AssignResult {
  const AssignResult({required this.assigned, required this.unchanged, required this.skipped});

  final List<String> assigned;
  final List<String> unchanged;
  final List<SkippedOrder> skipped;
}

class UnassignResult {
  const UnassignResult({required this.unassigned, required this.skipped});

  final List<String> unassigned;
  final List<SkippedOrder> skipped;
}

/// Chia, chia lại và bỏ chia đơn trên máy chủ.
class AssignmentRepository {
  AssignmentRepository({required ApiClient api, required String? Function() token}) : _api = api, _token = token;

  final ApiClient _api;
  final String? Function() _token;

  Future<dynamic> _call(String method, String path, [Object? body]) =>
      _api.request(method, path, token: _token(), body: body);

  /// Có [orderIds] thì máy chủ kèm nhãn lịch của từng người so với các đơn đó.
  Future<List<Assignee>> assignees(List<DateTime> dates, {List<String> orderIds = const []}) async {
    final query = [
      ...dates.map((date) => 'dates=${OrdersRepository.day(date)}').toSet(),
      if (orderIds.isNotEmpty) 'orderIds=${orderIds.join(',')}',
    ].join('&');
    final result = await _call('GET', '/orders/assignees${query.isEmpty ? '' : '?$query'}') as List<dynamic>;
    return result.map((item) => Assignee.fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<AssignResult> assign(List<String> orderIds, String assigneeId) async {
    final result =
        await _call('POST', '/orders/assign', {'orderIds': orderIds, 'assigneeId': assigneeId}) as Map<String, dynamic>;
    return AssignResult(
      assigned: (result['assigned'] as List<dynamic>).cast<String>(),
      unchanged: (result['unchanged'] as List<dynamic>).cast<String>(),
      skipped: _skipped(result['skipped']),
    );
  }

  Future<UnassignResult> unassign(List<String> orderIds) async {
    final result = await _call('POST', '/orders/unassign', {'orderIds': orderIds}) as Map<String, dynamic>;
    return UnassignResult(
      unassigned: (result['unassigned'] as List<dynamic>).cast<String>(),
      skipped: _skipped(result['skipped']),
    );
  }
}
