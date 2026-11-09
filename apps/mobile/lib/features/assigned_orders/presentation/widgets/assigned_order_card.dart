import 'package:flutter/material.dart';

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
  });

  final CourierOrder order;
  final VoidCallback onTap;

  /// Còn bản ghi liên hệ chưa gửi lên máy chủ.
  final bool pending;
  final List<PendingContact> pendingContacts;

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
                '${order.code} · ${order.packageName}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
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
