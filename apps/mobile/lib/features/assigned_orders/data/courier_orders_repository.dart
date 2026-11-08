import 'package:hive/hive.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'courier_order.dart';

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

  Future<void> clear() async {
    await box.clear();
  }

  String _day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
