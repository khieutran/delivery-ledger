import 'package:hive/hive.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'courier_order.dart';

/// Kết quả trả đơn về quản lý.
enum RejectOutcome {
  /// Máy chủ đã nhận, đơn về quản lý.
  done,

  /// Đơn đã không còn của mình (chia lại, hủy): bỏ khỏi máy.
  gone,

  /// Mất mạng: không đổi gì, trả đơn cần có mạng.
  offline,
}

class OrdersSnapshot {
  const OrdersSnapshot(this.orders, this.fetchedAt, {this.isCached = false});
  final List<CourierOrder> orders;
  final DateTime fetchedAt;
  final bool isCached;
}

class CourierOrdersRepository {
  CourierOrdersRepository({required this.api, required this.box, required this.token});
  final ApiClient api;
  final Box<dynamic> box;
  final String? Function() token;

  OrdersSnapshot? get cached {
    final raw = box.get('snapshot');
    if (raw == null) return null;
    final value = Map<String, dynamic>.from(raw as Map);
    return OrdersSnapshot(
      (value['orders'] as List).map((item) => CourierOrder.fromJson(Map<String, dynamic>.from(item as Map))).toList(),
      DateTime.parse(value['fetchedAt'] as String),
      isCached: true,
    );
  }

  Future<OrdersSnapshot> load({DateTime? from, DateTime? to}) async {
    final query = from == null ? '' : '?from=${_day(from)}&to=${_day(to ?? from.add(const Duration(days: 30)))}';
    try {
      final response = Map<String, dynamic>.from(await api.request('GET', '/me/orders$query', token: token()) as Map);
      final orders = (response['items'] as List).map((item) => Map<String, dynamic>.from(item as Map)).toList();
      final fetchedAt = DateTime.now().toUtc();
      await box.put('snapshot', {'fetchedAt': fetchedAt.toIso8601String(), 'orders': orders});
      return OrdersSnapshot(orders.map(CourierOrder.fromJson).toList(), fetchedAt);
    } on ConnectionException {
      final snapshot = cached;
      if (snapshot != null) return snapshot;
      rethrow;
    }
  }

  Future<CourierOrder> detail(String id) async {
    try {
      final response = await api.request('GET', '/me/orders/${Uri.encodeComponent(id)}', token: token());
      final data = Map<String, dynamic>.from(response as Map);
      return CourierOrder.fromJson(data);
    } on ConnectionException {
      final orders = cached?.orders ?? [];
      return orders.firstWhere((order) => order.id == id);
    }
  }

  /// Trả đơn về quản lý kèm lý do. Không xếp hàng chờ khi mất mạng vì quản lý cần biết ngay.
  Future<RejectOutcome> reject(String id, String reason) async {
    try {
      await api.request(
        'POST',
        '/me/orders/${Uri.encodeComponent(id)}/reject',
        token: token(),
        body: {'reason': reason},
      );
    } on ConnectionException {
      return RejectOutcome.offline;
    } on ApiException catch (error) {
      if (error.statusCode != 404 && error.statusCode != 409) rethrow;
      await _drop(id);
      return RejectOutcome.gone;
    }
    await _drop(id);
    return RejectOutcome.done;
  }

  Future<void> _drop(String id) async {
    final raw = box.get('snapshot');
    if (raw == null) return;
    final value = Map<String, dynamic>.from(raw as Map);
    final orders = (value['orders'] as List).where((item) => (item as Map)['id'] != id).toList();
    await box.put('snapshot', {...value, 'orders': orders});
  }

  Future<void> clear() async {
    await box.clear();
  }

  String _day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
