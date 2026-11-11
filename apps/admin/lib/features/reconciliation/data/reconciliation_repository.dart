import 'dart:math';

import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'reconciliation_models.dart';

String _day(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// UUID phiên bản 4 do trang quản lý sinh, để bấm lưu hai lần vẫn chỉ một phiếu.
String newTicketId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
      '${hex.substring(16, 20)}-${hex.substring(20)}';
}

/// Đơn chờ đối soát, phiếu, ca đã chốt (specs/011 US4). Mọi tổng tiền do máy chủ cộng.
class ReconciliationRepository {
  ReconciliationRepository({required ApiClient api, required String? Function() token}) : _api = api, _token = token;

  final ApiClient _api;
  final String? Function() _token;

  Future<dynamic> _call(String method, String path, [Object? body]) =>
      _api.request(method, path, token: _token(), body: body);

  String _query(Map<String, String?> values) {
    final parts = [
      for (final MapEntry(:key, :value) in values.entries)
        if (value != null) '$key=${Uri.encodeQueryComponent(value)}',
    ];
    return parts.isEmpty ? '' : '?${parts.join('&')}';
  }

  /// Nhân viên giao để lọc (mọi người trong danh sách nhân viên).
  Future<List<ReconPerson>> couriers() async {
    final result = await _call('GET', '/staff') as List<dynamic>;
    return [for (final item in result) ReconPerson.fromJson(item as Map<String, dynamic>)];
  }

  Future<List<ReconOrder>> openOrders(ReconFilter filter) async {
    final query = _query({
      'status': 'COMPLETED',
      'reconciled': 'false',
      'assignee': filter.courierId,
      'from': filter.from == null ? null : _day(filter.from!),
      'to': filter.to == null ? null : _day(filter.to!),
    });
    final result = await _call('GET', '/orders$query') as Map<String, dynamic>;
    return [for (final item in result['items'] as List<dynamic>) ReconOrder.fromJson(item as Map<String, dynamic>)];
  }

  Future<ReconPreview> preview(List<String> orderIds) async => ReconPreview.fromJson(
    await _call('POST', '/reconciliations/preview', {'orderIds': orderIds}) as Map<String, dynamic>,
  );

  Future<ReconTicket> create({
    required String id,
    required List<String> orderIds,
    required int receivedVnd,
    required String note,
  }) async => ReconTicket.fromJson(
    await _call('POST', '/reconciliations', {
          'id': id,
          'orderIds': orderIds,
          'receivedVnd': receivedVnd,
          'note': note,
          'transfersChecked': true,
        })
        as Map<String, dynamic>,
  );

  Future<List<ReconTicket>> tickets() async {
    final result = await _call('GET', '/reconciliations') as Map<String, dynamic>;
    return [for (final item in result['items'] as List<dynamic>) ReconTicket.fromJson(item as Map<String, dynamic>)];
  }

  Future<ReconTicket> ticket(String id) async =>
      ReconTicket.fromJson(await _call('GET', '/reconciliations/$id') as Map<String, dynamic>);

  Future<List<ShiftRow>> shifts(ReconFilter filter) async {
    final query = _query({
      'courierId': filter.courierId,
      'from': filter.from == null ? null : _day(filter.from!),
      'to': filter.to == null ? null : _day(filter.to!),
    });
    final result = await _call('GET', '/shifts$query') as Map<String, dynamic>;
    return [for (final item in result['items'] as List<dynamic>) ShiftRow.fromJson(item as Map<String, dynamic>)];
  }
}
