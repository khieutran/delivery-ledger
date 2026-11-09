import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../../../shared/formatters.dart';

import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import 'order_status_badge.dart';

/// Thẻ đơn dùng chung cho mục Chờ liên hệ (nền nhạt) và Đơn lên tuyến (nền đậm, có số thứ tự).
/// Góc phải là icon gọi xanh lá và nút Chỉ đường; màu thẻ cho biết đơn đã lên tuyến hay chưa.
class AssignedOrderCard extends StatelessWidget {
  const AssignedOrderCard({
    super.key,
    required this.order,
    required this.onTap,
    this.pending = false,
    this.pendingContacts = const [],
    this.showDate = false,
    this.number,
    this.onCall,
    this.onDirections,
    this.directionsKey,
    this.leg,
    this.onReject,
    this.onAgree,
    this.footer,
  });

  final CourierOrder order;
  final VoidCallback onTap;

  /// Còn bản ghi liên hệ chưa gửi lên máy chủ.
  final bool pending;
  final List<PendingContact> pendingContacts;

  /// Ở mục Chờ liên hệ, đơn của nhiều ngày nằm chung nên ghi ngày trên thẻ.
  final bool showDate;

  /// Số thứ tự trên tuyến; có thì thẻ mang màu Đơn lên tuyến.
  final int? number;

  final VoidCallback? onCall;
  final VoidCallback? onDirections;
  final Key? directionsKey;

  /// Dòng chặng nằm trong thẻ: chỉ đường từ đâu, cảnh báo.
  final Widget? leg;

  /// Có thì đáy thẻ có Từ chối và Đã liên hệ.
  final VoidCallback? onReject;
  final VoidCallback? onAgree;

  /// Phần cuối thẻ, ví dụ nút Lên, Xuống, kéo của tuyến.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final failures = order.failedContactCount + pendingContacts.where((item) => item.result == 'NOT_REACHED').length;
    final style = orderStatusStyle(number != null ? 'CONTACTED' : 'ASSIGNED');
    final color = style.foreground;
    final place = [order.address, order.district].where((part) => part.isNotEmpty).join(', ');
    return Material(
      key: const Key('order-card'),
      color: style.background,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  // Thẻ hẹp hoặc chữ phóng to: Chỉ đường xuống dưới các dòng thay vì đứng bên phải.
                  final stacked = constraints.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(10) > 13;
                  final title = Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (number != null) ...[_Number(value: number!, color: style.background), const SizedBox(width: 10)],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.customerName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: color, fontSize: 18, height: 1.25, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [order.code, order.packageName].where((part) => part.isNotEmpty).join(' · '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                      // Icon gọi đứng ở chỗ chữ trạng thái cũ.
                      if (onCall != null) ...[
                        const SizedBox(width: 8),
                        _CallButton(key: Key('card-call-${order.id}'), onPressed: order.phones.isEmpty ? null : onCall),
                      ],
                    ],
                  );
                  final details = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showDate) ...[
                        _Line(
                          icon: Icons.event_outlined,
                          text: '${formatDate(order.ceremonyDate)} · ${LunarDate.fromSolar(order.ceremonyDate).label}',
                          color: color,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 6),
                      ],
                      _Line(icon: Icons.place_outlined, text: place, color: color, maxLines: 2),
                      if (order.ceremonyTime.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _Line(icon: Icons.schedule, text: 'Có mặt: ${order.ceremonyTime}', color: color),
                      ],
                      if (failures > 0) ...[
                        const SizedBox(height: 6),
                        _Line(icon: Icons.phone_missed_outlined, text: '$failures lần chưa gọi được', color: color),
                      ],
                      if (pending) ...[
                        const SizedBox(height: 6),
                        _Line(icon: Icons.cloud_off_outlined, text: 'Chưa đồng bộ', color: color),
                      ],
                    ],
                  );
                  final directions = onDirections == null
                      ? null
                      : _DirectionsButton(key: directionsKey ?? Key('card-directions-${order.id}'), onPressed: onDirections!);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      title,
                      const SizedBox(height: 10),
                      if (directions == null)
                        details
                      else if (stacked) ...[
                        details,
                        const SizedBox(height: 8),
                        directions,
                      ] else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [Expanded(child: details), const SizedBox(width: 8), directions],
                        ),
                    ],
                  );
                },
              ),
              if (leg != null) ...[const SizedBox(height: 10), leg!],
              if (onReject != null || onAgree != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (onReject != null)
                      OutlinedButton(
                        key: Key('card-reject-${order.id}'),
                        onPressed: onReject,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: CourierColors.end,
                          backgroundColor: AppPalette.surface,
                          side: const BorderSide(color: CourierColors.end),
                          minimumSize: const Size(44, 48),
                        ),
                        child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Từ chối')),
                      ),
                    const SizedBox(width: 10),
                    if (onAgree != null)
                      Expanded(
                        child: FilledButton(
                          key: Key('card-agree-${order.id}'),
                          onPressed: onAgree,
                          style: FilledButton.styleFrom(minimumSize: const Size(44, 48)),
                          child: const FittedBox(fit: BoxFit.scaleDown, child: Text('Đã liên hệ')),
                        ),
                      ),
                  ],
                ),
              ],
              ?footer,
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon gọi: nền trắng, viền và icon xanh lá để nổi trên cả thẻ nhạt lẫn thẻ đậm.
class _CallButton extends StatelessWidget {
  const _CallButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Gọi khách',
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppPalette.surface,
        foregroundColor: CourierColors.start,
        disabledBackgroundColor: AppPalette.surface.withValues(alpha: .6),
        side: const BorderSide(color: CourierColors.start, width: 1.5),
        fixedSize: const Size(48, 48),
      ),
      icon: const Icon(Icons.call),
    );
  }
}

/// Nút Chỉ đường mở Google Maps, nền trắng chữ xanh như mẫu đã duyệt.
class _DirectionsButton extends StatelessWidget {
  const _DirectionsButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: AppPalette.surface,
        foregroundColor: AppPalette.primary,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      icon: const Icon(Icons.directions_outlined, size: 22),
      label: const Text('Chỉ đường'),
    );
  }
}

/// Số thứ tự trên tuyến.
class _Number extends StatelessWidget {
  const _Number({required this.value, required this.color});

  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppPalette.surface, shape: BoxShape.circle),
      child: Text('$value', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 15)),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.text, required this.color, this.maxLines = 1});

  final IconData icon;
  final String text;
  final Color color;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: color, fontSize: 15, height: 1.3),
          ),
        ),
      ],
    );
  }
}
