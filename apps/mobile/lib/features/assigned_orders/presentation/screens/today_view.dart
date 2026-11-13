import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../../../shared/formatters.dart';
import '../../data/courier_order.dart';
import '../../data/maps_links.dart';
import '../controllers/assigned_orders_controller.dart';
import '../controllers/run_controller.dart';
import '../../data/late_level.dart';
import '../widgets/delivery_card.dart';
import '../widgets/appear_once.dart';
import '../widgets/flashing_card.dart';
import '../widgets/lifted_card.dart';
import '../widgets/route_maps.dart';
import '../widgets/run_actions.dart';
import '../../data/order_status.dart';

/// Tab Giao hàng: tuyến hôm nay chia hai mục Đang giao (mở sẵn) và Đã giao (thu gọn sẵn); thẻ ba tầng,
/// Xuất phát và Tới nơi ngay trên thẻ (specs/012 US3).
class TodayView extends StatefulWidget {
  const TodayView({
    super.key,
    required this.controller,
    required this.onOpen,
    required this.onCall,
    required this.onShowPending,
    this.runs,
    this.launch,
    this.onDragging,
    this.onScrolling,
    this.onComplete,
    this.onOpenIncome,
  });

  final AssignedOrdersController controller;

  /// Chạy đơn (Phase 5); null thì thẻ không có nút chính.
  final RunController? runs;
  final Future<void> Function(CourierOrder order) onOpen;
  final void Function(CourierOrder order) onCall;

  /// Sang tab Chờ liên hệ khi hôm nay chưa có đơn.
  final VoidCallback onShowPending;

  /// Chỉ truyền trong test; mặc định mở Google Maps.
  final MapsLauncher? launch;

  /// Báo đang kéo thẻ (true) hay đã thả (false), để màn chính hoãn tự tải lại.
  final ValueChanged<bool>? onDragging;

  /// Báo đang vuốt danh sách (true) hay đã dừng (false), để màn chính hoãn tự tải lại (specs/010 R4).
  final ValueChanged<bool>? onScrolling;

  /// Mở Ảnh báo cáo, Thanh toán cho đơn đã tới (Phase 6); null thì thẻ đã tới không có nút chính.
  final void Function(CourierOrder order)? onComplete;

  /// Sang tab Thu nhập (chốt ca ở đó) từ ô "Đã giao hết đơn hôm nay" (Phase 012).
  final VoidCallback? onOpenIncome;

  @override
  State<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<TodayView> {
  AssignedOrdersController get _orders => widget.controller;

  /// Mở/thu gọn hai mục; không lưu, mỗi lần mở app về mặc định (FR-010).
  bool _goingOpen = true;
  bool _doneOpen = false;

  /// Mã đơn đã hiện từ trước; đơn có mã mới (sau lần tải đầu) xuất hiện bằng hiệu ứng (specs/010 R4).
  Set<String>? _seen;

  /// Đợt đơn mới gần nhất; giữ tới đợt sau để dựng lại không làm mất hiệu ứng đang chạy.
  Set<String> _arrived = const {};

  void _track(List<CourierOrder> items) {
    final seen = _seen;
    if (seen == null) {
      _seen = {for (final order in items) order.id};
      return;
    }
    final fresh = {
      for (final order in items)
        if (!seen.contains(order.id)) order.id,
    };
    if (fresh.isEmpty) return;
    seen.addAll(fresh);
    _arrived = fresh;
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollStartNotification) widget.onScrolling?.call(true);
    if (notification is ScrollEndNotification) widget.onScrolling?.call(false);
    return false;
  }

  String _statusOf(CourierOrder order) => widget.runs?.statusOf(order.id, order.status) ?? order.status;

  String _address(CourierOrder order) => mapsAddress(order.address, order.district);

  Future<void> _directions(CourierOrder order) async {
    final today = _orders.today();
    final index = today.stops.indexWhere((stop) => stop.id == order.id);
    final String? origin;
    if (index < 0) {
      origin = null;
    } else if (index == 0) {
      final company = _orders.routeOn(_orders.todayDay)?.companyAddress.trim() ?? '';
      origin = company.isEmpty ? null : company;
    } else {
      origin = _address(today.stops[index - 1]);
    }
    await launchMaps(
      context,
      legUri(origin: origin, destination: _address(order)),
      launch: widget.launch,
    );
  }

  Future<void> _wholeRoute() => openWholeRoute(
    context,
    companyAddress: _orders.routeOn(_orders.todayDay)?.companyAddress ?? '',
    stops: [
      for (final stop in _orders.today().stops)
        if (!isArrivedOrDone(_statusOf(stop))) _address(stop),
    ],
    launch: widget.launch,
  );

  @override
  Widget build(BuildContext context) {
    final runs = widget.runs;
    return ListenableBuilder(
      listenable: Listenable.merge([
        _orders,
        ?runs,
        if (runs?.completions case final Listenable completions) completions,
      ]),
      builder: (context, _) {
        final today = _orders.today();
        final day = _orders.todayDay;
        final dateRow = Padding(
          padding: const EdgeInsets.fromLTRB(2, 8, 0, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${formatDate(day)} · ${LunarDate.fromSolar(day).label}',
                  style: brandSerif(fontSize: 21, color: AppPalette.ink),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: const Key('whole-route'),
                onPressed: today.stops.isEmpty ? null : _wholeRoute,
                style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)),
                icon: const Icon(Icons.map_outlined, size: 20),
                label: const Text('Cả tuyến'),
              ),
            ],
          ),
        );
        if (today.stops.isEmpty && today.carryOver.isEmpty) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
            children: [
              dateRow,
              const SizedBox(height: 48),
              const Icon(Icons.event_available_outlined, size: 48, color: AppPalette.muted),
              const SizedBox(height: 12),
              Text(
                'Hôm nay chưa có đơn giao',
                textAlign: TextAlign.center,
                style: brandSerif(fontSize: 24, color: AppPalette.ink),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  key: const Key('show-pending'),
                  onPressed: widget.onShowPending,
                  child: const Text('Xem đơn chờ liên hệ'),
                ),
              ),
            ],
          );
        }
        final firstOpen = today.stops.where((stop) => !isArrivedOrDone(_statusOf(stop))).firstOrNull?.id;
        final openStops = today.stops.where((stop) => _statusOf(stop) != 'COMPLETED').toList();
        final going = [...today.carryOver, ...openStops];
        final done = today.stops.where((stop) => _statusOf(stop) == 'COMPLETED').toList()
          ..sort((a, b) => (_completedAt(a) ?? DateTime(0)).compareTo(_completedAt(b) ?? DateTime(0)));
        _track([...going, ...done]);
        final items = _goingOpen ? going : const <CourierOrder>[];
        final fixed = today.carryOver.length + openStops.where((stop) => isArrivedOrDone(_statusOf(stop))).length;
        final wage = done.fold<int>(0, (sum, order) => sum + (order.wageVnd ?? 0));
        final list = ReorderableListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
          buildDefaultDragHandles: false,
          header: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              dateRow,
              _SectionHeader(
                key: const Key('section-going'),
                title: 'Đang giao',
                count: going.length,
                open: _goingOpen,
                onTap: () => setState(() => _goingOpen = !_goingOpen),
              ),
            ],
          ),
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_goingOpen && going.isEmpty) _AllDelivered(onOpenIncome: widget.onOpenIncome),
              _SectionHeader(
                key: const Key('section-done'),
                title: 'Đã giao',
                count: done.length,
                open: _doneOpen,
                done: true,
                summary: wage > 0 ? 'công ${Vnd.format(wage)}' : null,
                onTap: () => setState(() => _doneOpen = !_doneOpen),
              ),
              if (_doneOpen)
                for (final order in done)
                  KeyedSubtree(
                    key: ValueKey('done-${order.id}'),
                    child: _card(order, index: today.stops.indexOf(order) + 1),
                  ),
            ],
          ),
          itemCount: items.length,
          onReorder: (from, to) => _reorder(items, fixed, from, to),
          proxyDecorator: liftedCardDecorator,
          onReorderStart: (_) {
            HapticFeedback.lightImpact();
            widget.onDragging?.call(true);
          },
          onReorderEnd: (_) => widget.onDragging?.call(false),
          itemBuilder: (context, index) {
            final order = items[index];
            final carried = index < today.carryOver.length;
            final card = AppearOnce(
              animate: _arrived.contains(order.id),
              child: carried
                  ? _card(order, dayNote: 'Hẹn ${_dayMonth(order.ceremonyDate)}')
                  : _card(order, index: today.stops.indexOf(order) + 1, firstOpen: firstOpen),
            );
            if (index < fixed) return KeyedSubtree(key: ValueKey(order.id), child: card);
            return Semantics(
              key: ValueKey(order.id),
              customSemanticsActions: {
                const CustomSemanticsAction(label: 'Đưa lên trước'): () => _orders.moveToday(order.id, -1),
                const CustomSemanticsAction(label: 'Đưa xuống sau'): () => _orders.moveToday(order.id, 1),
              },
              child: ReorderableDelayedDragStartListener(index: index, child: card),
            );
          },
        );
        return NotificationListener<ScrollNotification>(onNotification: _onScroll, child: list);
      },
    );
  }

  /// Thả thẻ: không lên trên đơn đã tới hay đơn quá hạn; lưu thứ tự các đơn chưa tới.
  void _reorder(List<CourierOrder> items, int fixed, int from, int to) {
    if (from < fixed) return;
    var target = to > from ? to - 1 : to;
    if (target < fixed) target = fixed;
    if (target == from) return;
    final open = items.sublist(fixed).map((order) => order.id).toList();
    open.insert(target - fixed, open.removeAt(from - fixed));
    _orders.reorderToday(open);
  }

  Widget _card(CourierOrder order, {int? index, String? dayNote, String? firstOpen}) {
    final runs = widget.runs;
    final status = _statusOf(order);
    final local = runs?.localRun(order.id);
    final primary = switch (status) {
      _ when runs == null => DeliveryPrimary.none,
      'CONTACTED' =>
        order.id == firstOpen && runs.active == null ? DeliveryPrimary.startSolid : DeliveryPrimary.startOutline,
      'ON_THE_WAY' => DeliveryPrimary.arrive,
      'ARRIVED' when widget.onComplete != null =>
        runs.completions?.reportReady(order.id) ?? false ? DeliveryPrimary.complete : DeliveryPrimary.report,
      _ => DeliveryPrimary.none,
    };
    final flows = runs == null ? null : RunFlows(controller: runs, onDirections: _directions);
    final late = _orders.lateOf(order);
    DeliveryCard card({bool flashing = false}) => DeliveryCard(
      order: order,
      index: index,
      dayNote: dayNote,
      status: status,
      startedAt: local?.startedAt ?? order.run?.startedAt,
      arrivedAt: local?.arrivedAt ?? order.run?.arrivedAt,
      completedAt: order.completion?.completedAt ?? runs?.completions?.completedAt(order.id),
      wageVnd: order.wageVnd,
      meters: local?.meters ?? order.run?.meters,
      unsynced: runs?.isUnsynced(order.id) ?? false,
      primary: primary,
      onTap: () => widget.onOpen(order),
      onCall: () => widget.onCall(order),
      onDirections: () => _directions(order),
      onPrimary: flows == null
          ? null
          : () => switch (primary) {
              DeliveryPrimary.arrive => flows.arrive(context),
              DeliveryPrimary.report || DeliveryPrimary.complete => widget.onComplete!(order),
              _ => flows.start(context, order),
            },
      late: late,
      flashing: flashing,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: late.kind == LateKind.none ? card() : FlashingCard(kind: late.kind, child: card(flashing: true)),
    );
  }

  DateTime? _completedAt(CourierOrder order) =>
      order.completion?.completedAt ?? widget.runs?.completions?.completedAt(order.id);

  String _dayMonth(DateTime day) => '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}';
}

/// Tiêu đề một mục: mũi tên mở/đóng, tên mục, số đơn; mục Đã giao có thêm tổng công bên phải.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    super.key,
    required this.title,
    required this.count,
    required this.open,
    required this.onTap,
    this.done = false,
    this.summary,
  });

  final String title;
  final int count;
  final bool open, done;
  final String? summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    expanded: open,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Row(
            children: [
              AnimatedRotation(
                turns: open ? 0 : -0.25,
                duration: const Duration(milliseconds: 180),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: CourierColors.line),
                  ),
                  child: const Icon(Icons.expand_more, size: 18, color: AppPalette.ink),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppPalette.ink),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 1),
                decoration: BoxDecoration(
                  color: done ? CourierColors.start : AppPalette.skyBottom,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              if (summary != null)
                Expanded(
                  child: Text(
                    summary!,
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: AppPalette.muted),
                  ),
                )
              else
                const Spacer(),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Mục Đang giao trống: báo đã giao hết, chốt ca ở tab Thu nhập (không có nút Chốt ca ở đây, FR-011).
class _AllDelivered extends StatelessWidget {
  const _AllDelivered({this.onOpenIncome});

  final VoidCallback? onOpenIncome;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('all-delivered'),
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFF9CC3A0), width: 1.5),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check, color: CourierColors.start),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'Đã giao hết đơn hôm nay',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: CourierColors.start),
              ),
            ),
          ],
        ),
        if (onOpenIncome != null)
          TextButton(
            key: const Key('open-income'),
            onPressed: onOpenIncome,
            child: const Text('Chốt ca ở tab Thu nhập'),
          ),
      ],
    ),
  );
}
