import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'orders_repository.dart';

/// Nhân viên có thể nhận đơn, kèm số đơn đang giữ trong các ngày đang xét.
class Assignee {
  const Assignee({required this.id, required this.fullName, required this.phone, required this.orderCount});

  factory Assignee.fromJson(Map<String, dynamic> json) => Assignee(
    id: json['id'] as String,
    fullName: json['fullName'] as String,
    phone: json['phone'] as String,
    orderCount: json['orderCount'] as int,
  );

  final String id;
  final String fullName;
  final String phone;
  final int orderCount;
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

  Future<List<Assignee>> assignees(List<DateTime> dates) async {
    final query = dates.map((date) => 'dates=${OrdersRepository.day(date)}').toSet().join('&');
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
