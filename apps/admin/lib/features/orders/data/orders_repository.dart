import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'order_models.dart';

/// Đơn hàng trên máy chủ.
class OrdersRepository {
  OrdersRepository({required ApiClient api, required String? Function() token}) : _api = api, _token = token;

  final ApiClient _api;
  final String? Function() _token;

  Future<dynamic> call(String method, String path, [Object? body]) =>
      _api.request(method, path, token: _token(), body: body);

  Future<OrderPage> list(OrderFilter filter) async {
    final result = await call('GET', '/orders${filter.toQueryString()}') as Map<String, dynamic>;
    return OrderPage(
      items: (result['items'] as List<dynamic>)
          .map((item) => OrderSummary.fromJson(item as Map<String, dynamic>))
          .toList(),
      districtCounts: (result['districtCounts'] as Map<String, dynamic>).map(
        (key, value) => MapEntry(key, value as int),
      ),
    );
  }

  Future<OrderSummary> get(String id) async =>
      OrderSummary.fromJson(await call('GET', '/orders/$id') as Map<String, dynamic>);
}
