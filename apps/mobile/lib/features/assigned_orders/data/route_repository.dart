import 'package:hive/hive.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'courier_order.dart';

enum RouteStatus { unconfirmed, confirmed, needsReconfirm }

const _statuses = {
  'UNCONFIRMED': RouteStatus.unconfirmed,
  'CONFIRMED': RouteStatus.confirmed,
  'NEEDS_RECONFIRM': RouteStatus.needsReconfirm,
};

/// Tuyến trong ngày của nhân viên: thứ tự đơn, địa chỉ công ty, ngưỡng sát giờ và trạng thái chốt.
class CourierRoute {
  CourierRoute.fromJson(Map<String, dynamic> json, {this.isCached = false})
    : companyName = (json['company'] as Map?)?['name'] as String? ?? '',
      companyAddress = (json['company'] as Map?)?['address'] as String? ?? '',
      nearMinutes = (json['nearMinutes'] as num? ?? 60).toInt(),
      lateMinutes = (json['lateMinutes'] as num? ?? 30).toInt(),
      status = _statuses[json['status']] ?? RouteStatus.unconfirmed,
      confirmedAt = json['confirmedAt'] == null ? null : DateTime.parse(json['confirmedAt'] as String),
      reasons = List<String>.from(json['reasons'] as List? ?? []),
      fetchedAt = json['fetchedAt'] == null ? null : DateTime.parse(json['fetchedAt'] as String),
      stops = (json['stops'] as List? ?? [])
          .map((item) => CourierOrder.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();

  final String companyName, companyAddress;
  final int nearMinutes;

  /// Nhắc trễ trước giờ hẹn bao nhiêu phút (Phase 5).
  final int lateMinutes;
  final RouteStatus status;
  final DateTime? confirmedAt;
  final List<String> reasons;
  final List<CourierOrder> stops;

  /// Lúc tải từ máy chủ, để ghi khi xem bản sao.
  final DateTime? fetchedAt;

  /// Đang xem bản sao trên máy vì mất mạng.
  final bool isCached;
}

enum ConfirmOutcome {
  /// Máy chủ đã lưu thứ tự.
  confirmed,

  /// Đơn trong ngày đã đổi; [ConfirmResult.route] là tuyến mới nhất để xếp lại.
  stale,

  /// Mất mạng: chốt tuyến cần có mạng.
  offline,
}

class ConfirmResult {
  const ConfirmResult(this.outcome, [this.route]);
  final ConfirmOutcome outcome;
  final CourierRoute? route;
}

/// Đọc và chốt tuyến; giữ bản sao từng ngày trong cùng hộp với đơn để đăng xuất là xóa.
class RouteRepository {
  RouteRepository({required this.api, required this.box, required this.token});
  final ApiClient api;
  final Box<dynamic> box;
  final String? Function() token;

  Future<CourierRoute> load(DateTime day) async {
    try {
      return await _fetch(day);
    } on ConnectionException {
      final raw = box.get(_key(day));
      if (raw == null) rethrow;
      return CourierRoute.fromJson(_map(raw), isCached: true);
    }
  }

  Future<ConfirmResult> confirm(DateTime day, List<String> orderIds) async {
    try {
      final response = await api.request(
        'POST',
        '/me/route/confirm',
        token: token(),
        body: {'day': _day(day), 'orderIds': orderIds},
      );
      return ConfirmResult(ConfirmOutcome.confirmed, await _save(day, response));
    } on ConnectionException {
      return const ConfirmResult(ConfirmOutcome.offline);
    } on ApiException catch (error) {
      if (error.code != 'ROUTE_STALE') rethrow;
      try {
        return ConfirmResult(ConfirmOutcome.stale, await _fetch(day));
      } on ConnectionException {
        return const ConfirmResult(ConfirmOutcome.offline);
      }
    }
  }

  Future<CourierRoute> _fetch(DateTime day) async =>
      _save(day, await api.request('GET', '/me/route?day=${_day(day)}', token: token()));

  Future<CourierRoute> _save(DateTime day, dynamic response) async {
    final json = {..._map(response), 'fetchedAt': DateTime.now().toUtc().toIso8601String()};
    await box.put(_key(day), json);
    return CourierRoute.fromJson(json);
  }

  Map<String, dynamic> _map(dynamic raw) => Map<String, dynamic>.from(raw as Map);

  String _key(DateTime day) => 'route:${_day(day)}';

  String _day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
