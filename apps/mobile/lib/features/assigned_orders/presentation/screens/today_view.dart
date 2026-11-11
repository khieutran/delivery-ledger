import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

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

/// Tab Đang giao: tuyến hôm nay, thẻ ba tầng, Xuất phát và Tới nơi ngay trên thẻ.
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
    this.onOpenShift,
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

  /// Mở Ca làm; nút Chốt ca thay chỗ Cả tuyến khi mọi đơn hôm nay đã hoàn thành (Phase 6).
  final VoidCallback? onOpenShift;

  @override
  State<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<TodayView> {
  AssignedOrdersController get _orders => widget.controller;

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
    final fresh = {for (final order in items) if (!seen.contains(order.id)) order.id};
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
      listenable: Listenable.merge([_orders, ?runs, if (runs?.completions case final Listenable completions) completions]),
      builder: (context, _) {
        final today = _orders.today();
        final day = _orders.todayDay;
        final allDone =
            today.stops.isNotEmpty &&
            today.carryOver.isEmpty &&
            today.stops.every((stop) => _statusOf(stop) == 'COMPLETED');
        final header = Padding(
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
              if (widget.onOpenShift != null && allDone)
                FilledButton.icon(
                  key: const Key('shift-open'),
                  onPressed: widget.onOpenShift,
                  style: FilledButton.styleFrom(minimumSize: const Size(44, 44)),
                  icon: const Icon(Icons.point_of_sale, size: 20),
                  label: const Text('Chốt ca'),
                )
              else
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
              header,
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
        final items = [...today.carryOver, ...today.stops];
        _track(items);
        final fixed = today.carryOver.length + today.stops.where((stop) => isArrivedOrDone(_statusOf(stop))).length;
        final list = ReorderableListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
          buildDefaultDragHandles: false,
          header: header,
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
                  : _card(order, index: index - today.carryOver.length + 1, firstOpen: firstOpen),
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

  String _dayMonth(DateTime day) => '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}';
}
