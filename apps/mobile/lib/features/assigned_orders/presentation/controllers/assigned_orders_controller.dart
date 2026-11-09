import 'package:flutter/foundation.dart';

import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import '../../data/courier_orders_repository.dart';
import '../../data/route_repository.dart';

class AssignedOrdersController extends ChangeNotifier {
  AssignedOrdersController(this.repository, {this.queue})
    : routes = RouteRepository(api: repository.api, box: repository.box, token: repository.token) {
    final snapshot = repository.cached;
    if (snapshot != null) _apply(snapshot);
    if (queue != null) {
      queue!.onRejected = (ids) {
        rejectedOrders = {...rejectedOrders, ...ids}.toList();
        notifyListeners();
      };
      queue!.onSynced = () {
        refresh(date: _lastDate);
      };
    }
  }

  final CourierOrdersRepository repository;

  /// Tuyến trong ngày; chung hộp dữ liệu với đơn nên đăng xuất là xóa luôn bản sao tuyến.
  final RouteRepository routes;
  final ContactQueue? queue;
  List<CourierOrder> orders = [];
  DateTime? fetchedAt;
  bool isCached = false;
  bool loading = false;
  Object? error;
  List<String> rejectedOrders = [];
  DateTime? _lastDate;

  Future<void> clear() async {
    await repository.clear();
    orders = [];
    fetchedAt = null;
    isCached = false;
    error = null;
    rejectedOrders = [];
    _lastDate = null;
    notifyListeners();
  }

  /// Tải mọi đơn từ hôm nay tới 30 ngày sau; [date] trước hôm nay (mở từ thông báo cũ) thì tải từ ngày đó.
  Future<void> refresh({DateTime? date}) async {
    _lastDate = date;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final today = DateTime.now();
      final past = date != null && date.isBefore(DateTime(today.year, today.month, today.day));
      _apply(await repository.load(from: past ? date : null, to: past ? today.add(const Duration(days: 30)) : null));
      if (queue != null) {
        final rejected = await queue!.sync();
        if (rejected.isNotEmpty) {
          rejectedOrders = {...rejectedOrders, ...rejected}.toList();
        }
      }
    } catch (exception) {
      error = exception;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  /// Trả đơn về quản lý; đơn biến khỏi danh sách khi máy chủ đã nhận hoặc đơn không còn của mình.
  Future<RejectOutcome> reject(String id, String reason) async {
    final outcome = await repository.reject(id, reason);
    if (outcome != RejectOutcome.offline) {
      orders = orders.where((order) => order.id != id).toList();
      notifyListeners();
    }
    return outcome;
  }

  void _apply(OrdersSnapshot snapshot) {
    orders = snapshot.orders;
    fetchedAt = snapshot.fetchedAt;
    isCached = snapshot.isCached;
    notifyListeners();
  }

  @override
  void dispose() {
    if (queue != null) {
      queue!.onRejected = null;
      queue!.onSynced = null;
    }
    super.dispose();
  }
}
