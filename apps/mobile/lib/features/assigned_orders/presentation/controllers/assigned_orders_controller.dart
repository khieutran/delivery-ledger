import 'package:flutter/foundation.dart';

import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import '../../data/courier_orders_repository.dart';
import '../../data/late_level.dart';
import '../../data/late_reminders.dart';
import '../../data/route_origins.dart';
import '../../data/route_repository.dart';
import '../../data/order_status.dart';

/// Đơn của tab Đang giao: tuyến hôm nay và đơn đang chạy quá hạn từ hôm trước.
class TodayList {
  const TodayList(this.stops, this.carryOver);
  final List<CourierOrder> stops;
  final List<CourierOrder> carryOver;
}

/// Tuyến một ngày sau hôm nay ở tab Chờ liên hệ: số đơn đã liên hệ và trạng thái chốt.
class UpcomingDay {
  const UpcomingDay(this.day, this.orderCount, this.route);
  final DateTime day;
  final int orderCount;

  /// Null khi chưa tải được tuyến ngày đó (mất mạng, chưa có bản lưu).
  final CourierRoute? route;
}

/// Ba số trên đầu tab Đang giao.
typedef DeliveryCounts = ({int waiting, int done, int late});

/// Ba số trên đầu tab Chờ liên hệ.
typedef ContactCounts = ({int waiting, int contacted, int notReached});

class AssignedOrdersController extends ChangeNotifier {
  AssignedOrdersController(this.repository, {this.queue, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      routes = RouteRepository(api: repository.api, box: repository.box, token: repository.token) {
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
  final DateTime Function() _now;

  /// Tuyến trong ngày; chung hộp dữ liệu với đơn nên đăng xuất là xóa luôn bản sao tuyến.
  final RouteRepository routes;
  final ContactQueue? queue;
  List<CourierOrder> orders = [];
  DateTime? fetchedAt;
  bool isCached = false;

  /// Lúc tải gần nhất tới được máy chủ (theo đồng hồ của controller).
  DateTime? _freshAt;

  /// Vừa tải được từ máy chủ trong khoảng [within]: màn mở ngay sau khi tải sẵn lúc đăng nhập không tải lại.
  bool isFresh(Duration within) {
    final at = _freshAt;
    return at != null && !isCached && error == null && _now().difference(at) < within;
  }

  bool loading = false;
  Object? error;
  List<String> rejectedOrders = [];

  /// Bản hoàn thành bị máy chủ từ chối (đơn bị lấy lại hoặc hủy): báo như kết quả liên hệ bị bỏ (Phase 6).
  void markRejected(List<String> orderIds) {
    final codes = [
      for (final id in orderIds) orders.where((order) => order.id == id).firstOrNull?.code ?? id,
    ];
    rejectedOrders = {...rejectedOrders, ...codes}.toList();
    notifyListeners();
  }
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

  /// Đơn của lượt đang chạy trên máy (Phase 5); null khi không chạy.
  String? Function()? activeOrderId;

  /// Giờ tới của lượt đã tới trên máy mà chưa gửi.
  DateTime? Function(String orderId)? arrivedAtOf;

  /// Đơn đang chạy có ngày hẹn trước hôm nay, tải riêng vì danh sách đơn chỉ từ hôm nay.
  List<CourierOrder> _carryOver = [];

  bool isAgreed(String id) => _agreed.contains(id);

  DateTime get now => _now();

  /// Đầu mỗi phút: dựng lại để số phút gần trễ, trễ và số Trễ trên đầu đổi theo giờ.
  void tick() => notifyListeners();

  /// Hôm nay theo giờ Việt Nam.
  DateTime get todayDay {
    final vn = _now().toUtc().add(const Duration(hours: 7));
    return DateTime(vn.year, vn.month, vn.day);
  }

  /// Ngày tab Chờ liên hệ lo: ngày mai, ngày gọi khách và chốt tuyến.
  DateTime get contactDay {
    final today = todayDay;
    return DateTime(today.year, today.month, today.day + 1);
  }

  String _status(CourierOrder order) => statusOf?.call(order.id, order.status) ?? order.status;

  /// Thứ tự vừa đổi trên máy theo ngày, dùng tới khi tải lại được tuyến (đã áp thứ tự chờ gửi).
  final Map<String, List<String>> _localOrder = {};

  /// Tuyến hôm nay: đơn đã tới lên đầu theo giờ tới, đơn chưa tới giữ thứ tự tuyến.
  TodayList today() {
    var stops = routeStopsFor(todayDay);
    final local = _localOrder[_dayKey(todayDay)];
    if (local != null) {
      final rank = {for (var index = 0; index < local.length; index++) local[index]: index};
      stops = [...stops]..sort((a, b) => (rank[a.id] ?? 1 << 20).compareTo(rank[b.id] ?? 1 << 20));
    }
    DateTime? arrivedAt(CourierOrder order) => arrivedAtOf?.call(order.id) ?? order.run?.arrivedAt;
    final done = stops.where((order) => isArrivedOrDone(_status(order))).toList()
      ..sort((a, b) => (arrivedAt(a) ?? DateTime(0)).compareTo(arrivedAt(b) ?? DateTime(0)));
    final open = stops.where((order) => !isArrivedOrDone(_status(order)));
    final carry = _carryOver.where((order) => _status(order) == 'ON_THE_WAY').toList();
    return TodayList([...done, ...open], carry);
  }

  /// Nhân viên đổi thứ tự các đơn chưa tới của hôm nay ([openIds] theo thứ tự mới). Đơn đã tới luôn đứng đầu.
  /// Lưu lên máy chủ như chốt tuyến; mất mạng thì giữ trên máy và gửi khi có mạng (research R6).
  Future<void> reorderToday(List<String> openIds) async {
    final day = todayDay;
    final key = _dayKey(day);
    final done = [
      for (final stop in today().stops)
        if (isArrivedOrDone(_status(stop))) stop.id,
    ];
    final wanted = [...done, ...openIds.where((id) => !done.contains(id))];
    _localOrder[key] = wanted;
    notifyListeners();
    final onServer = {for (final stop in _routes[key]?.stops ?? const <CourierOrder>[]) stop.id};
    await routes.saveOrder(day, [for (final id in wanted) if (onServer.contains(id)) id]);
    try {
      _routes[key] = await routes.load(day);
      _localOrder.remove(key);
    } catch (_) {
      // Chưa có bản lưu tuyến: giữ thứ tự trên máy tới lần tải sau.
    }
    notifyListeners();
  }

  /// Đưa một đơn chưa tới của hôm nay lên ([delta] = -1) hoặc xuống (+1) một bậc; dùng ở chi tiết đơn.
  Future<void> moveToday(String id, int delta) {
    final open = [
      for (final stop in today().stops)
        if (!isArrivedOrDone(_status(stop))) stop.id,
    ];
    final from = open.indexOf(id);
    final to = from + delta;
    if (from < 0 || to < 0 || to >= open.length) return Future.value();
    open.insert(to, open.removeAt(from));
    return reorderToday(open);
  }

  /// Ngưỡng cảnh báo trễ của công ty, lấy từ tuyến đã tải.
  int get lateMinutes => _routes[_dayKey(todayDay)]?.lateMinutes ?? (_routes.values.isEmpty ? 30 : _routes.values.first.lateMinutes);

  LateLevel lateOf(CourierOrder order) =>
      lateLevel(order, status: _status(order), now: _now(), lateMinutes: lateMinutes);

  DeliveryCounts deliveryCounts() {
    final stops = today().stops;
    // Đã giao = Hoàn thành (Phase 6); đơn Đã tới còn ảnh và thu tiền nên vẫn tính Chờ giao.
    final done = stops.where((order) => _status(order) == 'COMPLETED').length;
    final late = stops.where((order) => lateOf(order).kind == LateKind.late).length;
    return (waiting: stops.length - done, done: done, late: late);
  }

  /// Đơn vừa bấm Đã liên hệ hoặc có kết quả "Đã gọi được" đang chờ gửi thì coi như đã liên hệ.
  String contactStatusOf(CourierOrder order) {
    final reached = queue?.pending.any((item) => item.orderId == order.id && item.result == 'REACHED') ?? false;
    return reached || isAgreed(order.id) ? 'CONTACTED' : _status(order);
  }

  /// Đơn còn phải gọi khách, ngày gần trước, cùng ngày thì giờ sớm trước.
  List<CourierOrder> pendingOrders() {
    String time(CourierOrder order) => order.ceremonyTime.isEmpty ? '99:99' : order.ceremonyTime;
    return orders.where((order) => contactStatusOf(order) == 'ASSIGNED').toList()..sort((a, b) {
      final day = a.ceremonyDate.compareTo(b.ceremonyDate);
      return day != 0 ? day : time(a).compareTo(time(b));
    });
  }

  /// Các ngày sau hôm nay có đơn đã liên hệ, gần trước (research R7).
  List<UpcomingDay> upcoming() {
    final today = todayDay;
    final counts = <String, (DateTime, int)>{};
    for (final order in orders) {
      if (!order.ceremonyDate.isAfter(today) || contactStatusOf(order) != 'CONTACTED') continue;
      final key = _dayKey(order.ceremonyDate);
      final (day, count) = counts[key] ?? (order.ceremonyDate, 0);
      counts[key] = (day, count + 1);
    }
    final days = counts.entries.map((entry) => UpcomingDay(entry.value.$1, entry.value.$2, _routes[entry.key])).toList()
      ..sort((a, b) => a.day.compareTo(b.day));
    return days;
  }

  /// Chốt tuyến một ngày tới theo thứ tự máy chủ đang giữ (thứ tự trong màn Xem tuyến tự chốt ở đó).
  Future<ConfirmOutcome> confirmDay(DateTime day) async {
    final key = _dayKey(day);
    final ids = [for (final stop in _routes[key]?.stops ?? const <CourierOrder>[]) stop.id];
    final result = await routes.confirm(day, ids);
    if (result.route != null) _routes[key] = result.route!;
    notifyListeners();
    return result.outcome;
  }

  /// Màn Xem tuyến vừa chốt hoặc tải lại tuyến một ngày: cập nhật ô Tuyến ngày mai.
  void routeChanged(DateTime day, CourierRoute route) {
    _routes[_dayKey(day)] = route;
    notifyListeners();
  }

  /// Số trên đầu tab Chờ liên hệ. Đã liên hệ chỉ tính đơn từ ngày mai; đơn hôm nay thuộc tab Đang giao.
  ContactCounts contactCounts() {
    final waiting = pendingOrders();
    final today = todayDay;
    return (
      waiting: waiting.length,
      contacted: orders
          .where((order) => order.ceremonyDate.isAfter(today) && contactStatusOf(order) == 'CONTACTED')
          .length,
      notReached: waiting.where((order) => order.failedContactCount > 0).length,
    );
  }

  /// Số đơn ngày mai còn chờ gọi khách.
  int tomorrowPending() =>
      pendingOrders().where((order) => _dayKey(order.ceremonyDate) == _dayKey(contactDay)).length;

  /// Tải riêng đơn của lượt đang chạy nếu không có trong danh sách (đơn của ngày đã qua).
  Future<void> _loadCarryOver() async {
    final id = activeOrderId?.call();
    if (id == null || orders.any((order) => order.id == id)) {
      _carryOver = [];
      return;
    }
    if (_carryOver.any((order) => order.id == id)) return;
    try {
      final order = await repository.detail(id);
      _carryOver = order.ceremonyDate.isBefore(todayDay) ? [order] : [];
    } catch (_) {
      // Không tải được: thử lại ở lần tải sau.
    }
  }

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

  /// Tuyến đã tải của [day] (bản máy chủ hoặc bản lưu); null khi chưa tải được.
  CourierRoute? routeOn(DateTime day) => _routes[_dayKey(day)];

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
    _freshAt = null;
    error = null;
    rejectedOrders = [];
    _lastDate = null;
    _routes.clear();
    _localOrder.clear();
    _carryOver = [];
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
      try {
        await routes.flushPending();
      } catch (_) {
        // Thứ tự chờ gửi lại ở lần tải sau.
      }
      await _loadRoutes();
      await _loadCarryOver();
      await syncReminders();
      _freshAt = isCached ? null : _now();
    } catch (exception) {
      error = exception;
      _freshAt = null;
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
