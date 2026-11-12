import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../data/route_repository.dart';
import '../controllers/assigned_orders_controller.dart';
import 'delivery_card.dart';

/// Đầu tab Chờ liên hệ: ô Tuyến ngày mai (chốt tuyến ở đây) và một dòng gọn cho mỗi ngày sau đó.
class UpcomingRoutes extends StatefulWidget {
  const UpcomingRoutes({
    super.key,
    required this.today,
    required this.days,
    required this.onOpen,
    required this.onConfirm,
    this.tomorrowPending = 0,
  });

  final DateTime today;
  final List<UpcomingDay> days;

  /// Mở màn Xem tuyến của một ngày.
  final void Function(DateTime day) onOpen;

  /// Chốt tuyến của một ngày theo thứ tự hiện có.
  final Future<ConfirmOutcome> Function(DateTime day) onConfirm;

  /// Số đơn ngày mai còn chờ gọi; dùng cho dòng báo khi ngày mai chưa có đơn đã liên hệ.
  final int tomorrowPending;

  @override
  State<UpcomingRoutes> createState() => _UpcomingRoutesState();
}

class _UpcomingRoutesState extends State<UpcomingRoutes> {
  bool _confirming = false;

  static String _dm(DateTime day) => '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}';

  static String _key(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  static String _status(CourierRoute? route) => switch (route?.status) {
    null => 'Chưa tải được tuyến',
    RouteStatus.unconfirmed => 'Chưa chốt',
    RouteStatus.confirmed => route!.confirmedAt == null ? '✓ Đã chốt' : '✓ Đã chốt ${vnClock(route.confirmedAt!)}',
    RouteStatus.needsReconfirm =>
      route!.reasons.isEmpty ? 'Cần chốt lại' : 'Cần chốt lại: ${route.reasons.join('; ')}',
  };

  Future<void> _confirm(DateTime day) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _confirming = true);
    try {
      final outcome = await widget.onConfirm(day);
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (outcome) {
            ConfirmOutcome.confirmed => 'Đã chốt tuyến ngày ${_dm(day)}.',
            ConfirmOutcome.stale => 'Đơn ngày ${_dm(day)} đã thay đổi. Xem lại tuyến rồi chốt lại.',
            ConfirmOutcome.offline => 'Cần có mạng để chốt tuyến. Thử lại khi có mạng.',
          }),
        ),
      );
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tomorrow = widget.today.add(const Duration(days: 1));
    final days = widget.days;
    final first = days.isNotEmpty && DateUtils.isSameDay(days.first.day, tomorrow) ? days.first : null;
    final later = first == null ? days : days.skip(1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (first != null) _tomorrow(first) else _noTomorrow(tomorrow),
        for (final day in later)
          InkWell(
            key: Key('upcoming-${_key(day.day)}'),
            onTap: () => widget.onOpen(day.day),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppPalette.surface,
                border: Border.all(color: CourierColors.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.route_outlined, size: 20, color: AppPalette.muted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_dm(day.day)} · ${day.orderCount} đơn · ${_status(day.route)}',
                      style: const TextStyle(color: AppPalette.ink, fontSize: 15),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppPalette.muted),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _tomorrow(UpcomingDay day) {
    final route = day.route;
    final canConfirm = route != null && route.status != RouteStatus.confirmed;
    final done = route?.status == RouteStatus.confirmed;
    return Container(
      key: const Key('upcoming-tomorrow'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        border: Border.all(color: CourierColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tuyến ngày mai ${_dm(day.day)}',
            style: const TextStyle(color: AppPalette.ink, fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            '${day.orderCount} đơn đã liên hệ · ${_status(route)}',
            style: TextStyle(
              color: done ? CourierColors.start : AppPalette.muted,
              fontSize: 14,
              fontWeight: done ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton(
                key: Key('route-open-${_key(day.day)}'),
                onPressed: () => widget.onOpen(day.day),
                style: OutlinedButton.styleFrom(minimumSize: const Size(44, 44)),
                child: const Text('Xem tuyến'),
              ),
              if (canConfirm)
                FilledButton.icon(
                  key: const Key('route-confirm'),
                  onPressed: _confirming ? null : () => _confirm(day.day),
                  style: FilledButton.styleFrom(minimumSize: const Size(44, 44)),
                  icon: const Icon(Icons.check),
                  label: Text(_confirming ? 'Đang chốt…' : 'Chốt tuyến'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Ngày mai chưa có đơn đã liên hệ: báo rõ để nhân viên không tưởng app lỗi.
  Widget _noTomorrow(DateTime tomorrow) {
    final pending = widget.tomorrowPending;
    return Container(
      key: const Key('upcoming-tomorrow-empty'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: AppPalette.surface,
        border: Border.all(color: CourierColors.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_note_outlined, size: 20, color: AppPalette.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              pending == 0
                  ? 'Ngày mai ${_dm(tomorrow)} chưa có đơn'
                  : 'Ngày mai ${_dm(tomorrow)} còn $pending đơn chờ liên hệ, gọi xong mới chốt được tuyến',
              style: const TextStyle(color: AppPalette.ink, fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}
