import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../data/courier_order.dart';
import '../../data/late_level.dart';
import '../../data/track_meter.dart';

/// Nút chính ở đáy thẻ giao.
enum DeliveryPrimary { none, startSolid, startOutline, arrive, report, complete }

/// Giờ Việt Nam HH:mm, không theo múi giờ của máy.
String vnClock(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  return '${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')}';
}

/// Thẻ một đơn trong tab Đang giao và màn Xem tuyến: thông tin, dòng trạng thái, một hàng nút.
/// Chỉ hiển thị; thao tác truyền vào qua callback.
class DeliveryCard extends StatelessWidget {
  const DeliveryCard({
    super.key,
    required this.order,
    required this.status,
    this.index,
    this.dayNote,
    this.startedAt,
    this.arrivedAt,
    this.completedAt,
    this.wageVnd,
    this.meters,
    this.unsynced = false,
    this.primary = DeliveryPrimary.none,
    this.onTap,
    this.onCall,
    this.onDirections,
    this.onPrimary,
    this.late = LateLevel.none,
    this.flashing = false,
  });

  final CourierOrder order;

  /// Trạng thái đã tính cả thao tác chạy đơn chưa gửi.
  final String status;

  /// Số thứ tự trong tuyến; null với đơn quá hạn từ hôm trước.
  final int? index;

  /// Ghi chú thay số thứ tự, ví dụ "Hẹn 10/11".
  final String? dayNote;
  final DateTime? startedAt, arrivedAt, completedAt;

  /// Công giao của đơn do máy chủ tính (Phase 6); null khi chưa có.
  final int? wageVnd;
  final int? meters;
  final bool unsynced;
  final DeliveryPrimary primary;
  final VoidCallback? onTap, onCall, onDirections, onPrimary;

  /// Gần trễ hoặc trễ: dải trên đầu thẻ, nền vàng hoặc đỏ, chữ màu mực.
  final LateLevel late;

  /// Thẻ nằm trên nền chớp của `FlashingCard`: nền thẻ trong suốt để thấy nền chớp phía sau.
  final bool flashing;

  bool get _warning => late.kind != LateKind.none;
  WarningColors get _warn => late.kind == LateKind.late ? WarningColors.late : WarningColors.soon;

  /// Hoàn thành (Phase 6): thẻ đậm, nhãn xanh, không có hàng nút. Đã tới vẫn còn việc (ảnh, thu tiền).
  bool get _done => status == 'COMPLETED';
  bool get _arrived => status == 'ARRIVED';
  bool get _going => status == 'ON_THE_WAY' || _arrived;

  OrderStatusStyle get _style => _done
      ? OrderStatusStyle.done
      : _going
      ? OrderStatusStyle.shipping
      : OrderStatusStyle.pending;

  @override
  Widget build(BuildContext context) {
    final style = _style;
    final fg = _warning ? AppPalette.ink : style.foreground;
    return Material(
      key: Key('delivery-card-${order.id}'),
      color: _warning ? (flashing ? Colors.transparent : _warn.still) : style.background,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [if (_warning) _banner(), _body(context, fg)],
        ),
      ),
    );
  }

  Widget _banner() {
    final warn = _warn;
    final soon = late.kind == LateKind.soon;
    final style = TextStyle(color: warn.bannerText, fontSize: 15, fontWeight: FontWeight.w700);
    return Container(
      key: Key('late-banner-${order.id}'),
      color: warn.banner,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          Icon(soon ? Icons.schedule : Icons.warning_amber_rounded, size: 18, color: warn.bannerText),
          const SizedBox(width: 8),
          Expanded(child: Text(soon ? 'Gần trễ' : 'Trễ giờ', style: style)),
          Text(soon ? 'Còn ${late.minutes} phút' : 'Trễ ${late.minutes} phút', style: style),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, Color fg) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _head(fg),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: 2),
            Icon(Icons.place_outlined, size: 18, color: fg),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                [order.address, order.district].where((part) => part.isNotEmpty).join(', '),
                style: TextStyle(color: fg, fontSize: 15),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Divider(height: 1, color: fg.withValues(alpha: 0.22)),
        const SizedBox(height: 10),
        _status(fg),
        if (unsynced)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                Icon(Icons.cloud_off_outlined, size: 18, color: fg),
                const SizedBox(width: 6),
                Text('Chưa đồng bộ', style: TextStyle(color: fg, fontSize: 15)),
              ],
            ),
          ),
        if (!_done) ...[const SizedBox(height: 10), _actions(context)],
      ],
    ),
  );

  Widget _head(Color fg) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (index != null) ...[_Number(index!, light: !_done && !_going, ink: _warning), const SizedBox(width: 10)],
      Expanded(
        flex: 3,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (dayNote != null)
              Text(
                dayNote!,
                style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w700),
              ),
            Text(
              order.customerName,
              style: TextStyle(color: fg, fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              [order.code, if (order.packageName.isNotEmpty) order.packageName].join(' · '),
              style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      // Giờ có mặt chữ lớn; màn hẹp hoặc chữ phóng to thì thu nhỏ thay vì tràn.
      Flexible(
        flex: 2,
        child: Align(
          alignment: Alignment.topRight,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.topRight,
            child: order.ceremonyTime.isEmpty
                ? Text('Chưa hẹn giờ', style: TextStyle(color: fg, fontSize: 14))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(order.ceremonyTime, style: brandSerif(fontSize: 28, color: fg)),
                      Text('giờ có mặt', style: TextStyle(color: fg, fontSize: 12)),
                    ],
                  ),
          ),
        ),
      ),
    ],
  );

  String _doneText(DateTime? at) {
    final head = at == null ? 'Hoàn thành' : 'Hoàn thành ${vnClock(at)}';
    if (wageVnd != null) return '$head · công ${Vnd.format(wageVnd!)}';
    return unsynced ? '$head · công tính sau khi gửi' : head;
  }

  Widget _status(Color fg) {
    if (_done) {
      final at = completedAt ?? arrivedAt;
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          key: Key('done-tag-${order.id}'),
          padding: const EdgeInsets.fromLTRB(8, 5, 12, 5),
          decoration: BoxDecoration(color: CourierColors.doneTag, borderRadius: BorderRadius.circular(20)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, size: 18, color: CourierColors.doneTagText),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _doneText(at),
                  style: const TextStyle(color: CourierColors.doneTagText, fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final text = _arrived
        ? (arrivedAt == null ? 'Đã tới' : 'Đã tới ${vnClock(arrivedAt!)} · ${formatKm(meters)}')
        : _going && startedAt != null
        ? 'Đang giao · xuất phát ${vnClock(startedAt!)}'
        : (_going ? 'Đang giao' : 'Chờ giao');
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: _going ? const Color(0xFF8EF0A0) : fg, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _actions(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final roomy = constraints.maxWidth / scale >= 300;
      return Row(
        children: [
          Tooltip(
            message: 'Gọi khách',
            child: _square(
              key: Key('run-call-${order.id}'),
              color: CourierColors.start,
              onPressed: order.phones.isEmpty ? null : onCall,
              child: const Icon(Icons.call, semanticLabel: 'Gọi khách'),
            ),
          ),
          const SizedBox(width: 8),
          roomy
              ? OutlinedButton.icon(
                  key: Key('run-maps-${order.id}'),
                  onPressed: onDirections,
                  style: _outlined(AppPalette.primary),
                  icon: const Icon(Icons.directions_outlined, size: 22),
                  label: const Text('Chỉ đường'),
                )
              : Tooltip(
                  message: 'Chỉ đường',
                  child: _square(
                    key: Key('run-maps-${order.id}'),
                    color: AppPalette.primary,
                    onPressed: onDirections,
                    child: const Icon(Icons.directions_outlined, size: 22, semanticLabel: 'Chỉ đường'),
                  ),
                ),
          if (primary != DeliveryPrimary.none) ...[const SizedBox(width: 8), Expanded(child: _primary())],
        ],
      );
    },
  );

  Widget _primary() {
    final (label, icon) = switch (primary) {
      DeliveryPrimary.arrive => ('Tới nơi', Icons.photo_camera_outlined),
      DeliveryPrimary.report => ('Ảnh báo cáo', Icons.add_a_photo_outlined),
      DeliveryPrimary.complete => ('Hoàn thành đơn', Icons.task_alt),
      _ => ('Xuất phát', Icons.two_wheeler),
    };
    final content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon), const SizedBox(width: 8), Text(label)]),
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    const size = Size(44, 48);
    return switch (primary) {
      DeliveryPrimary.startSolid => FilledButton(
        key: Key('run-start-${order.id}'),
        onPressed: onPrimary,
        style: FilledButton.styleFrom(
          backgroundColor: CourierColors.start,
          foregroundColor: Colors.white,
          minimumSize: size,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: content,
      ),
      DeliveryPrimary.startOutline => OutlinedButton(
        key: Key('run-start-${order.id}'),
        onPressed: onPrimary,
        style: _outlined(CourierColors.start),
        child: content,
      ),
      DeliveryPrimary.report || DeliveryPrimary.complete => FilledButton(
        key: Key(primary == DeliveryPrimary.report ? 'primary-report-${order.id}' : 'primary-complete-${order.id}'),
        onPressed: onPrimary,
        style: FilledButton.styleFrom(
          backgroundColor: CourierColors.start,
          foregroundColor: Colors.white,
          minimumSize: size,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: content,
      ),
      _ => FilledButton(
        key: Key('run-arrive-${order.id}'),
        onPressed: onPrimary,
        style: FilledButton.styleFrom(
          backgroundColor: AppPalette.surface,
          foregroundColor: AppPalette.primary,
          side: const BorderSide(color: AppPalette.primary, width: 1.5),
          minimumSize: size,
          shape: shape,
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: content,
      ),
    };
  }

  ButtonStyle _outlined(Color color) => OutlinedButton.styleFrom(
    backgroundColor: AppPalette.surface,
    foregroundColor: color,
    side: BorderSide(color: color, width: 1.5),
    minimumSize: const Size(44, 48),
    padding: const EdgeInsets.symmetric(horizontal: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );

  Widget _square({required Key key, required Color color, required VoidCallback? onPressed, required Widget child}) =>
      SizedBox(
        width: 48,
        height: 48,
        child: OutlinedButton(
          key: key,
          onPressed: onPressed,
          style: _outlined(color).copyWith(padding: const WidgetStatePropertyAll(EdgeInsets.zero)),
          child: child,
        ),
      );
}

class _Number extends StatelessWidget {
  const _Number(this.value, {required this.light, this.ink = false});

  final int value;

  /// Thẻ nền sáng thì số nền xanh chữ trắng; thẻ nền đậm thì ngược lại.
  final bool light;

  /// Thẻ đang cảnh báo trễ: số nền mực chữ trắng.
  final bool ink;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: ink ? AppPalette.ink : (light ? OrderStatusStyle.shipping.background : AppPalette.surface),
      shape: BoxShape.circle,
    ),
    child: Text(
      '$value',
      style: TextStyle(
        color: ink || light ? Colors.white : OrderStatusStyle.done.background,
        fontWeight: FontWeight.w700,
        fontSize: 15,
      ),
    ),
  );
}
