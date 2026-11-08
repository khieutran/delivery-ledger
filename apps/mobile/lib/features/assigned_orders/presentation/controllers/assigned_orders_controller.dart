import 'package:flutter/foundation.dart';

import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import '../../data/courier_orders_repository.dart';

class AssignedOrdersController extends ChangeNotifier {
  AssignedOrdersController(this.repository, {this.queue}) {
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

  Future<void> refresh({DateTime? date}) async {
    _lastDate = date;
    loading = true;
    error = null;
    notifyListeners();
    try {
      _apply(await repository.load(from: date, to: date));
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
