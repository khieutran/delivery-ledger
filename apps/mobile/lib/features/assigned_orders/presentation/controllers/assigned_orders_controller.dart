import 'package:flutter/foundation.dart';

import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import '../../data/courier_orders_repository.dart';
import '../../data/late_reminders.dart';
import '../../data/route_origins.dart';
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

  /// Tuyến đã tải theo ngày (`yyyy-mm-dd`), để biết đơn cuối khi chỉ đường cho thẻ chờ.
  final Map<String, CourierRoute> _routes = {};

  /// Đơn nhân viên vừa bấm Đã liên hệ trên máy, theo thứ tự bấm, chưa thấy trong tuyến của máy chủ.
  final List<String> _agreed = [];

  /// Số vừa gọi cho từng đơn, dùng khi bấm Đã liên hệ.
  final Map<String, String> _lastDialed = {};

  /// Nhắc trễ trên máy (Phase 5); null thì không đặt nhắc.
  LateReminders? reminders;

  /// Trạng thái đơn tính cả thao tác chạy đơn chưa đồng bộ.
  String Function(String orderId, String serverStatus)? statusOf;

  bool isAgreed(String id) => _agreed.contains(id);

  /// Đặt lại nhắc trễ theo đơn đang giữ và ngưỡng của công ty.
  Future<void> syncReminders() async {
    final scheduler = reminders;
    if (scheduler == null) return;
    final lateMinutes = _routes.values.isEmpty ? 30 : _routes.values.first.lateMinutes;
    try {
      await scheduler.sync(orders, lateMinutes: lateMinutes, statusOf: statusOf);
    } catch (_) {
      // Máy không cho đặt thông báo: bỏ qua, phía quản lý vẫn thấy cảnh báo trễ.
    }
  }

  void noteDialed(String id, String phone) => _lastDialed[id] = phone;

  /// Đơn đã lên tuyến của [day]: theo tuyến máy chủ, rồi tới đơn vừa đồng ý trên máy.
  List<CourierOrder> routeStopsFor(DateTime day) {
    final server = _routes[_dayKey(day)]?.stops ?? const <CourierOrder>[];
    return [...server, ...unsyncedStopsFor(day)];
  }

  /// Đơn vừa đồng ý trên máy mà tuyến máy chủ chưa có.
  List<CourierOrder> unsyncedStopsFor(DateTime day) {
    final server = {for (final stop in _routes[_dayKey(day)]?.stops ?? const <CourierOrder>[]) stop.id};
    final byId = {for (final order in orders) order.id: order};
    return [
      for (final id in _agreed)
        if (!server.contains(id) && byId[id] != null && _dayKey(byId[id]!.ceremonyDate) == _dayKey(day)) byId[id]!,
    ];
  }

  /// Điểm đi khi chỉ đường cho một thẻ chờ.
  LegOrigin originFor(CourierOrder order) {
    final company = _routes.values.isEmpty ? null : _routes.values.first;
    return originForPending(
      routeStops: routeStopsFor(order.ceremonyDate),
      companyName: company?.companyName ?? '',
      companyAddress: company?.companyAddress ?? '',
    );
  }

  /// Đánh dấu đơn đã đồng ý (đã ghi Đã gọi được qua hàng chờ), đưa vào cuối tuyến trên máy.
  void markAgreed(CourierOrder order) {
    if (!_agreed.contains(order.id)) _agreed.add(order.id);
    notifyListeners();
  }

  /// Nhân viên bấm Đã liên hệ: ghi Đã gọi được qua hàng chờ (mất mạng vẫn ghi) và đưa đơn lên cuối tuyến.
  /// Trả false khi máy chủ báo đơn không còn của mình.
  Future<bool> agree(CourierOrder order) async {
    markAgreed(order);
    final phone = _lastDialed[order.id] ?? (order.phones.isEmpty ? 'không có số' : order.phones.first);
    final rejected = await queue?.record(orderId: order.id, result: 'REACHED', phone: phone) ?? const <String>[];
    if (rejected.contains(order.id)) {
      _agreed.remove(order.id);
      orders = orders.where((item) => item.id != order.id).toList();
      notifyListeners();
      return false;
    }
    notifyListeners();
    return true;
  }

  /// Tải tuyến của những ngày có đơn đang giữ; lỗi mạng thì giữ bản đã có.
  Future<void> _loadRoutes() async {
    final days = {for (final order in orders) _dayKey(order.ceremonyDate): order.ceremonyDate};
    for (final entry in days.entries) {
      try {
        _routes[entry.key] = await routes.load(entry.value);
      } catch (_) {
        // Không có mạng và chưa có bản sao: thẻ chờ đi từ đơn vừa đồng ý hoặc công ty đã biết.
      }
    }
    final onServer = {for (final route in _routes.values) ...route.stops.map((stop) => stop.id)};
    final held = {for (final order in orders) order.id};
    _agreed.removeWhere((id) => onServer.contains(id) || !held.contains(id));
  }

  static String _dayKey(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  Future<void> clear() async {
    await repository.clear();
    orders = [];
    fetchedAt = null;
    isCached = false;
    error = null;
    rejectedOrders = [];
    _lastDate = null;
    _routes.clear();
    _agreed.clear();
    _lastDialed.clear();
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
      await _loadRoutes();
      await syncReminders();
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
