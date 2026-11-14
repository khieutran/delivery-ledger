import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Một đơn hoàn thành chưa vào ca, số tiền do máy chủ tính.
class ShiftOrder {
  ShiftOrder.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      code = json['code'] as String? ?? '',
      customerName = json['customerName'] as String? ?? '',
      method = json['method'] as String? ?? 'NONE',
      cashVnd = (json['cashVnd'] as num? ?? 0).toInt(),
      wageVnd = (json['wageVnd'] as num? ?? 0).toInt();

  final String id, code, customerName, method;
  final int cashVnd, wageVnd;
}

/// Ca đang mở: đơn chưa chốt và ba tổng (specs/011 contracts/api.md `GET /me/shift`).
class OpenShift {
  OpenShift.fromJson(Map<String, dynamic> json)
    : orders = [
        for (final item in json['orders'] as List? ?? []) ShiftOrder.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
      cashVnd = (json['cashVnd'] as num? ?? 0).toInt(),
      wageVnd = (json['wageVnd'] as num? ?? 0).toInt(),
      dueVnd = (json['dueVnd'] as num? ?? 0).toInt(),
      openCount = (json['openCount'] as num? ?? 0).toInt();

  final List<ShiftOrder> orders;
  final int cashVnd, wageVnd, dueVnd, openCount;
}

/// Ca đã chốt.
class ClosedShift {
  ClosedShift.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      closedAt = DateTime.parse(json['closedAt'] as String),
      orderCount = (json['orderCount'] as num).toInt(),
      cashVnd = (json['cashVnd'] as num).toInt(),
      wageVnd = (json['wageVnd'] as num).toInt(),
      dueVnd = (json['dueVnd'] as num).toInt(),
      reconciled = json['reconciled'] as bool? ?? false;

  final String id;
  final DateTime closedAt;
  final int orderCount, cashVnd, wageVnd, dueVnd;
  final bool reconciled;
}

class ShiftRepository {
  ShiftRepository({required this.api, required this.token});

  final ApiClient api;
  final String? Function() token;

  /// JSON gốc của ca đang mở, để còn lưu bản offline (specs/012 R6).
  Future<Map<String, dynamic>> currentJson() async =>
      Map<String, dynamic>.from(await api.request('GET', '/me/shift', token: token()) as Map);

  Future<OpenShift> current() async => OpenShift.fromJson(await currentJson());

  Future<List<ClosedShift>> history() async {
    final body = Map<String, dynamic>.from(await api.request('GET', '/me/shifts', token: token()) as Map);
    return [for (final item in body['items'] as List) ClosedShift.fromJson(Map<String, dynamic>.from(item as Map))];
  }

  Future<ClosedShift> close(String id) async => ClosedShift.fromJson(
    Map<String, dynamic>.from(await api.request('POST', '/me/shifts', token: token(), body: {'id': id}) as Map),
  );
}
