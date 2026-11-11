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

enum SaveOrderOutcome {
  /// Máy chủ đã lưu thứ tự mới.
  saved,

  /// Mất mạng: giữ thứ tự trên máy, gửi lại khi có mạng.
  offline,

  /// Tuyến đổi liên tục trên máy chủ: bỏ thứ tự trên máy, dùng tuyến máy chủ.
  stale,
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
      return _route(day, _map(raw), cached: true);
    }
  }

  /// Lưu thứ tự giao nhân viên vừa đổi trong ngày (research R6): gửi như chốt tuyến; mất mạng thì giữ
  /// trên máy và gửi lại ở [flushPending]; tuyến đổi (409) thì giữ thứ tự tương đối, nối đơn mới, gửi lại một lần.
  Future<SaveOrderOutcome> saveOrder(DateTime day, List<String> orderIds) async {
    await box.put(_pendingKey(day), orderIds);
    var result = await confirm(day, orderIds);
    if (result.outcome == ConfirmOutcome.stale) {
      final merged = _ordered(orderIds, [for (final stop in result.route!.stops) stop.id]);
      await box.put(_pendingKey(day), merged);
      result = await confirm(day, merged);
    }
    switch (result.outcome) {
      case ConfirmOutcome.confirmed:
        await box.delete(_pendingKey(day));
        return SaveOrderOutcome.saved;
      case ConfirmOutcome.offline:
        return SaveOrderOutcome.offline;
      case ConfirmOutcome.stale:
        await box.delete(_pendingKey(day));
        return SaveOrderOutcome.stale;
    }
  }

  /// Gửi các thứ tự còn chờ (gọi sau mỗi lần tải được dữ liệu).
  Future<void> flushPending() async {
    final keys = box.keys.whereType<String>().where((key) => key.startsWith('pendingOrder:')).toList();
    for (final key in keys) {
      final day = DateTime.parse(key.substring('pendingOrder:'.length));
      final ids = List<String>.from(box.get(key) as List);
      if (await saveOrder(day, ids) == SaveOrderOutcome.offline) return;
    }
  }

  /// Xếp [current] theo thứ tự tương đối của [wanted]; đơn không có trong [wanted] nối cuối theo thứ tự cũ.
  static List<String> _ordered(List<String> wanted, List<String> current) {
    final present = current.toSet();
    return [
      for (final id in wanted)
        if (present.contains(id)) id,
      for (final id in current)
        if (!wanted.contains(id)) id,
    ];
  }

  /// Tuyến từ dữ liệu máy chủ hoặc bản lưu, áp thứ tự đang chờ gửi nếu có.
  CourierRoute _route(DateTime day, Map<String, dynamic> json, {bool cached = false}) {
    final pending = box.get(_pendingKey(day));
    if (pending is! List) return CourierRoute.fromJson(json, isCached: cached);
    final stops = [for (final item in json['stops'] as List? ?? []) Map<String, dynamic>.from(item as Map)];
    final byId = {for (final stop in stops) stop['id'] as String: stop};
    final order = _ordered(List<String>.from(pending), [for (final stop in stops) stop['id'] as String]);
    return CourierRoute.fromJson({...json, 'stops': [for (final id in order) byId[id]]}, isCached: cached);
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
    return _route(day, json);
  }

  Map<String, dynamic> _map(dynamic raw) => Map<String, dynamic>.from(raw as Map);

  String _key(DateTime day) => 'route:${_day(day)}';

  String _pendingKey(DateTime day) => 'pendingOrder:${_day(day)}';

  String _day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
