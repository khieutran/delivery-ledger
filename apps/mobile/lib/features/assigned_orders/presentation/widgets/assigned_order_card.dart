import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../../../shared/formatters.dart';

import '../../data/contact_queue.dart';
import '../../data/courier_order.dart';
import 'order_status_badge.dart';

/// Thẻ đơn mang màu trạng thái, cùng khuôn thẻ đơn đã duyệt.
class AssignedOrderCard extends StatelessWidget {
  const AssignedOrderCard({
    super.key,
    required this.order,
    required this.onTap,
    this.pending = false,
    this.pendingContacts = const [],
    this.showDate = false,
    this.onCall,
    this.onReject,
  });

  final CourierOrder order;
  final VoidCallback onTap;

  /// Còn bản ghi liên hệ chưa gửi lên máy chủ.
  final bool pending;
  final List<PendingContact> pendingContacts;

  /// Ở mục Chờ liên hệ, đơn của nhiều ngày nằm chung nên ghi ngày trên thẻ.
  final bool showDate;

  /// Có thì hiện hai nút Gọi và Từ chối ngay trên thẻ.
  final VoidCallback? onCall;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final failures = order.failedContactCount + pendingContacts.where((item) => item.result == 'NOT_REACHED').length;
    final status = pendingContacts.any((item) => item.result == 'REACHED') ? 'CONTACTED' : order.status;
    final style = orderStatusStyle(status);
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      order.customerName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: color, fontSize: 18, height: 1.25, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OrderStatusBadge(status: status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [order.code, order.packageName].where((part) => part.isNotEmpty).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              if (showDate) ...[
                _Line(
                  icon: Icons.event_outlined,
                  text: '${formatDate(order.ceremonyDate)} · ${LunarDate.fromSolar(order.ceremonyDate).label}',
                  color: color,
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
              if (onCall != null || onReject != null) ...[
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
                          minimumSize: const Size(44, 44),
                        ),
                        child: const Text('Từ chối'),
                      ),
                    const SizedBox(width: 10),
                    if (onCall != null)
                      Expanded(
                        child: FilledButton.icon(
                          key: Key('card-call-${order.id}'),
                          onPressed: order.phones.isEmpty ? null : onCall,
                          style: FilledButton.styleFrom(minimumSize: const Size(44, 44)),
                          icon: const Icon(Icons.call, size: 20),
                          label: const Text('Gọi'),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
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
