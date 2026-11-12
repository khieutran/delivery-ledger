import 'dart:typed_data';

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

  /// Ảnh báo cáo hoặc ảnh chuyển khoản của đơn hoàn thành (Phase 6).
  Future<Uint8List> completionPhoto(String id) {
    final api = _api;
    if (api is! HttpApiClient) throw const ConnectionException();
    return api.bytes('/completion-photos/${Uri.encodeComponent(id)}', token: _token());
  }

  static String day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  /// Chỉ số các dòng trùng đơn còn mở trên máy chủ.
  Future<List<int>> checkDuplicates(List<({String phone, DateTime date})> rows) async {
    final result =
        await call('POST', '/orders/import/check', {
              'rows': [
                for (final row in rows) {'phone': row.phone, 'ceremonyDate': day(row.date)},
              ],
            })
            as Map<String, dynamic>;
    return (result['duplicates'] as List<dynamic>).cast<int>();
  }

  /// Lưu các dòng đã chọn trong một lần. Trả về số đơn đã lưu.
  Future<int> importOrders({
    required String fileName,
    required int rowCount,
    required List<Map<String, dynamic>> rows,
  }) async {
    final result =
        await call('POST', '/orders/import', {'fileName': fileName, 'rowCount': rowCount, 'rows': rows})
            as Map<String, dynamic>;
    return result['saved'] as int;
  }

  Future<OrderSummary> create(Map<String, dynamic> input) async =>
      OrderSummary.fromJson(await call('POST', '/orders', input) as Map<String, dynamic>);

  Future<OrderSummary> update(String id, Map<String, dynamic> changes) async =>
      OrderSummary.fromJson(await call('PATCH', '/orders/$id', changes) as Map<String, dynamic>);

  Future<OrderSummary> cancel(String id) async =>
      OrderSummary.fromJson(await call('POST', '/orders/$id/cancel') as Map<String, dynamic>);
}
