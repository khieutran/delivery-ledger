import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';
import '../../../catalog/presentation/controllers/catalog_controller.dart';

import '../../../completion/presentation/screens/report_photos_screen.dart';
import '../../../completion/presentation/controllers/completion_controller.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../data/courier_order.dart';
import '../../data/maps_links.dart';
import '../controllers/assigned_orders_controller.dart';
import '../controllers/auto_refresh.dart';
import '../controllers/minute_ticker.dart';
import '../controllers/run_controller.dart';
import '../widgets/route_maps.dart';
import '../widgets/appear_once.dart';
import '../widgets/assigned_order_card.dart';
import '../widgets/order_actions.dart';
import '../widgets/orders_header.dart';
import '../widgets/upcoming_routes.dart';
import 'assigned_order_detail_screen.dart';
import 'route_view.dart';
import 'today_view.dart';
import '../../data/order_status.dart';

/// Hai tab: Đang giao (tuyến hôm nay, mở mặc định) và Chờ liên hệ (đơn còn phải gọi khách).
enum _Tab { delivery, pending }

/// Màn Giao Hàng: tab Đang giao để chạy đơn hôm nay; tab Chờ liên hệ để gọi khách, bấm Đã liên hệ
/// (đơn lên tuyến ngày đó) hoặc Từ chối.
class AssignedOrdersScreen extends StatefulWidget {
  const AssignedOrdersScreen({
    super.key,
    required this.controller,
    this.initialDate,
    this.launch,
    this.runs,
    this.completion,
    this.onOpenIncome,
    this.catalog,
  });

  final AssignedOrdersController controller;

  /// Mở từ thông báo của một ngày: hôm nay thì vào Đang giao, ngày khác vào Chờ liên hệ.
  final DateTime? initialDate;

  /// Chỉ truyền trong test; mặc định mở app Google Maps.
  final MapsLauncher? launch;

  /// Chạy đơn (Phase 5); null thì thẻ giao không có nút chính.
  final RunController? runs;

  /// Hoàn thành đơn (Phase 6); null thì thẻ đã tới không có nút Ảnh báo cáo.
  final CompletionController? completion;

  /// Sang tab Thu nhập (chốt ca ở đó) từ ô Đã giao hết đơn hôm nay (Phase 012).
  final VoidCallback? onOpenIncome;

  /// Tra cứu gói, mẫu bày trí từ chi tiết đơn (specs/013).
  final CatalogController? catalog;

  @override
  State<AssignedOrdersScreen> createState() => _AssignedOrdersScreenState();
}

class _AssignedOrdersScreenState extends State<AssignedOrdersScreen> with WidgetsBindingObserver {
  _Tab _tab = _Tab.delivery;
  late final MinuteTicker _ticker = MinuteTicker(onTick: () => _state.tick(), now: () => _state.now);
  bool _dragging = false;

  /// Đang vuốt danh sách: hoãn tự tải lại tới khi dừng (specs/010 R4).
  bool _scrolling = false;
  late final AutoRefresh _auto = AutoRefresh(load: _load, busy: () => _dragging || _scrolling);

  /// Mã đơn chờ đã hiện; đợt đơn mới gần nhất xuất hiện bằng hiệu ứng (specs/010 R4).
  Set<String>? _seenPending;
  Set<String> _arrivedPending = const {};

  void _trackPending(List<CourierOrder> shown) {
    final seen = _seenPending;
    if (seen == null) {
      if (shown.isNotEmpty) _seenPending = {for (final order in shown) order.id};
      return;
    }
    final fresh = {for (final order in shown) if (!seen.contains(order.id)) order.id};
    if (fresh.isEmpty) return;
    seen.addAll(fresh);
    _arrivedPending = fresh;
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollStartNotification) _scrolling = true;
    if (notification is ScrollEndNotification) _scrolling = false;
    return false;
  }

  /// Tải lại; true khi tới được máy chủ.
  Future<bool> _load() async {
    await _state.refresh();
    return !_state.isCached && _state.error == null;
  }

  /// Kéo danh sách xuống để làm mới.
  Future<void> _pull() async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await _load();
    _auto.loaded(ok: ok);
    if (ok) return;
    final at = _state.fetchedAt;
    messenger.showSnackBar(
      SnackBar(content: Text(at == null ? 'Chưa có mạng.' : 'Chưa có mạng. Đang xem dữ liệu lúc ${_cacheTime(at)}.')),
    );
  }

  AssignedOrdersController get _state => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _openDay(widget.initialDate);
    _state.addListener(_changed);
    _ticker.start();
    _auto.start();
    // Vừa tải sẵn lúc đăng nhập (specs/010 R1) thì không tải lại lần nữa.
    if (widget.initialDate != null || !_state.isFresh(const Duration(seconds: 30))) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _state.refresh(date: widget.initialDate));
    }
  }

  /// Ngày khác hôm nay (từ thông báo đơn mới) thì vào Chờ liên hệ; còn lại vào Đang giao.
  void _openDay(DateTime? date) {
    final day = date == null ? null : DateTime(date.year, date.month, date.day);
    _tab = day == null || day == _state.todayDay ? _Tab.delivery : _Tab.pending;
  }

  @override
  void didUpdateWidget(covariant AssignedOrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
      widget.controller.refresh();
    }
    if (oldWidget.initialDate != widget.initialDate && widget.initialDate != null) {
      setState(() => _openDay(widget.initialDate));
      _state.refresh(date: widget.initialDate);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _auto.resume();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _auto.pause();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _auto.dispose();
    _state.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Chi tiết đơn. Từ màn Xem tuyến thì [onMoveUp], [onMoveDown] do màn đó truyền; từ tab Đang giao thì
  /// tính theo tuyến hôm nay.
  Future<void> _open(CourierOrder order, {VoidCallback? onMoveUp, VoidCallback? onMoveDown}) async {
    final fromPlan = onMoveUp != null || onMoveDown != null;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ListenableBuilder(
          listenable: _state,
          builder: (context, _) {
            final open = [
              for (final stop in _state.today().stops)
                if (!isArrivedOrDone(widget.runs?.statusOf(stop.id, stop.status) ?? stop.status)) stop.id,
            ];
            final index = open.indexOf(order.id);
            return AssignedOrderDetailScreen(
              order: order,
              queue: _state.queue,
              controller: _state,
              runs: widget.runs,
              movable: fromPlan || index >= 0,
              onMoveUp: fromPlan ? onMoveUp : (index > 0 ? () => _state.moveToday(order.id, -1) : null),
              onMoveDown: fromPlan
                  ? onMoveDown
                  : (index >= 0 && index < open.length - 1 ? () => _state.moveToday(order.id, 1) : null),
              onComplete: widget.completion == null ? null : () => _complete(order),
              catalog: widget.catalog,
            );
          },
        ),
      ),
    );
    if (mounted) _state.refresh();
  }

  /// Ảnh báo cáo rồi Thanh toán cho đơn đã tới (Phase 6).
  Future<void> _complete(CourierOrder order) async {
    final completion = widget.completion;
    if (completion == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => ReportPhotosScreen(controller: completion, order: order)),
    );
  }

  /// Màn Xem tuyến của một ngày tới: sắp xếp, xem cảnh báo, chốt tuyến.
  Future<void> _openRoute(DateTime day) async {
    final label = '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}';
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text('Tuyến ngày $label')),
          body: RouteView(
            repository: _state.routes,
            day: day,
            queue: _state.queue,
            launch: widget.launch,
            extraStops: _state.unsyncedStopsFor(day),
            onCall: _call,
            onOpen: _open,
            onChanged: (route) => _state.routeChanged(day, route),
            onReject: (order, reason) => rejectOrder(context, controller: _state, order: order, initialReason: reason),
          ),
        ),
      ),
    );
    if (mounted) _state.refresh();
  }

  Future<void> _call(CourierOrder order) async {
    final chosen = await callAndRecord(
      context,
      order: order,
      queue: _state.queue,
      onDialed: (phone) => _state.noteDialed(order.id, phone),
    );
    if (chosen?.result == 'REACHED') _state.markAgreed(order);
    if (chosen != null && mounted) setState(() {});
  }

  /// Đã liên hệ: đơn lên cuối tuyến của ngày đó.
  Future<void> _agree(CourierOrder order) async {
    final messenger = ScaffoldMessenger.of(context);
    final kept = await _state.agree(order);
    if (!kept) {
      messenger.showSnackBar(SnackBar(content: Text('Đơn ${order.code} không còn thuộc về bạn hoặc đã hủy.')));
      return;
    }
    final number = _state.routeStopsFor(order.ceremonyDate).indexWhere((stop) => stop.id == order.id) + 1;
    final waiting = _state.queue?.hasPending(order.id) ?? false;
    final day = '${order.ceremonyDate.day.toString().padLeft(2, '0')}/${order.ceremonyDate.month.toString().padLeft(2, '0')}';
    messenger.showSnackBar(
      SnackBar(
        content: Text('${order.code} đã lên tuyến ngày $day, là đơn số $number${waiting ? ' · chưa đồng bộ' : ''}'),
      ),
    );
  }

  /// Chỉ đường từ đơn cuối của tuyến cùng ngày (hoặc công ty) tới đơn đang chờ.
  Future<void> _directions(CourierOrder order) async {
    final uri = legUri(origin: _state.originFor(order).address, destination: mapsAddress(order.address, order.district));
    try {
      if (await (widget.launch ?? openMaps)(uri)) return;
    } on Exception {
      // Báo lỗi bên dưới.
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không mở được bản đồ.')));
    }
  }

  Future<void> _reject(CourierOrder order) => rejectOrder(context, controller: _state, order: order);

  List<HeaderStat> _stats() {
    if (_tab == _Tab.delivery) {
      final counts = _state.deliveryCounts();
      return [
        HeaderStat('stat-waiting', 'Chờ giao', counts.waiting),
        HeaderStat('stat-done', 'Đã giao', counts.done),
        HeaderStat('stat-late', 'Trễ', counts.late, alert: counts.late > 0),
      ];
    }
    final counts = _state.contactCounts();
    return [
      HeaderStat('stat-pending', 'Chờ liên hệ', counts.waiting),
      HeaderStat('stat-contacted', 'Đã liên hệ', counts.contacted),
      HeaderStat('stat-not-reached', 'Chưa gọi được', counts.notReached),
    ];
  }

  Widget _tabs() {
    final today = _state.today();
    return SegmentedButton<_Tab>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: _Tab.delivery,
          label: Text(
            'Giao hàng (${today.stops.length + today.carryOver.length})',
            key: const Key('tab-delivery'),
          ),
        ),
        ButtonSegment(
          value: _Tab.pending,
          label: Text('Chờ liên hệ (${_state.pendingOrders().length})', key: const Key('tab-pending')),
        ),
      ],
      selected: {_tab},
      onSelectionChanged: (value) => setState(() => _tab = value.first),
    );
  }

  @override
  Widget build(BuildContext context) {
    final runs = widget.runs;
    return ListenableBuilder(
      listenable: Listenable.merge([_state, ?runs]),
      builder: (context, _) => Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OrdersHeader(date: _tab == _Tab.pending ? _state.contactDay : _state.todayDay, stats: _stats()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
              child: Row(
                children: [
                  Expanded(child: _tabs()),
                  const SizedBox(width: 12),
                ],
              ),
            ),
            if (_state.isCached && _state.fetchedAt != null)
              _Notice(icon: Icons.cloud_off_outlined, text: 'Đang xem dữ liệu lúc ${_cacheTime(_state.fetchedAt!)}'),
            for (final id in _state.rejectedOrders)
              _Notice(
                icon: Icons.info_outline,
                text: 'Đơn $id không còn thuộc về bạn hoặc đã hủy; kết quả chờ gửi đã được bỏ.',
              ),
            for (final code in runs?.takenOrders ?? const <String>[])
              _Notice(
                icon: Icons.info_outline,
                text: 'Đơn $code đã bị quản lý lấy lại hoặc hủy; app đã dừng ghi quãng đường.',
              ),
            Expanded(
              child: _tab == _Tab.pending
                  ? _body(_state.pendingOrders())
                  : RefreshIndicator(
                      onRefresh: _pull,
                      child: TodayView(
                        controller: _state,
                        runs: runs,
                        launch: widget.launch,
                        onOpen: _open,
                        onCall: _call,
                        onShowPending: () => setState(() => _tab = _Tab.pending),
                        onDragging: (value) => _dragging = value,
                        onScrolling: (value) => _scrolling = value,
                        onComplete: widget.completion == null ? null : _complete,
                        onOpenIncome: widget.onOpenIncome,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mục Chờ liên hệ: đơn còn phải gọi khách của mọi ngày.
  Widget _body(List<CourierOrder> shown) {
    if (_state.loading && _state.orders.isEmpty) return const StateView.loading();
    if (_state.error != null && _state.orders.isEmpty) {
      return StateView.error(message: 'Không tải được đơn. Kiểm tra kết nối rồi thử lại.', onRetry: _state.refresh);
    }
    _trackPending(shown);
    final upcoming = UpcomingRoutes(
      today: _state.todayDay,
      days: _state.upcoming(),
      onOpen: _openRoute,
      onConfirm: _state.confirmDay,
      tomorrowPending: _state.tomorrowPending(),
    );
    return RefreshIndicator(
      onRefresh: _pull,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        // Dựng dần: chỉ thẻ sắp lên màn hình mới được dựng (specs/010 R4).
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          itemCount: 1 + (shown.isEmpty ? 1 : shown.length),
          itemBuilder: (context, index) {
            if (index == 0) return upcoming;
            if (shown.isEmpty) {
              return SizedBox(
                height: MediaQuery.sizeOf(context).height * .4,
                child: StateView.empty(
                  icon: Icons.task_alt,
                  title: 'Không còn đơn chờ liên hệ',
                  message: 'Đơn mới được chia sẽ hiện ở đây.',
                  actionLabel: 'Thử lại',
                  onAction: _state.refresh,
                ),
              );
            }
            final order = shown[index - 1];
            return Padding(
              key: ValueKey(order.id),
              padding: const EdgeInsets.only(bottom: 12),
              child: AppearOnce(
                animate: _arrivedPending.contains(order.id),
                child: AssignedOrderCard(
                  order: order,
                  pending: _state.queue?.hasPending(order.id) ?? false,
                  pendingContacts: _state.queue?.pending.where((item) => item.orderId == order.id).toList() ?? [],
                  showDate: true,
                  onTap: () => _open(order),
                  onCall: () => _call(order),
                  onDirections: () => _directions(order),
                  leg: _PendingOrigin(label: _state.originFor(order).label),
                  onReject: () => _reject(order),
                  onAgree: () => _agree(order),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _cacheTime(DateTime utc) {
    final local = utc.toUtc().add(const Duration(hours: 7));
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')} '
        '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
  }
}

/// Dòng trên thẻ chờ cho biết Chỉ đường sẽ đi từ đâu.
class _PendingOrigin extends StatelessWidget {
  const _PendingOrigin({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .6), borderRadius: BorderRadius.circular(10)),
      child: Text(
        'Chỉ đường từ $label',
        style: const TextStyle(color: AppPalette.ink, fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }
}

/// Dòng báo nhỏ dưới tiêu đề: đang xem dữ liệu cũ, đơn bị lấy lại, đơn đang chạy bị lấy lại.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppPalette.noticeSurface, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppPalette.noticeText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(color: AppPalette.noticeText, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
