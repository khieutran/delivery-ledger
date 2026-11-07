import 'package:flutter/material.dart';

import '../../../../data/models/order_model.dart';
import '../order_stage.dart';

/// Thẻ đơn mang màu trạng thái.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, required this.customerName, required this.onTap, this.onLongPress});

  final OrderModel order;
  final String customerName;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final stage = OrderStage.of(order);
    final color = stage.style.foreground;
    return Material(
      key: const Key('order-card'),
      color: stage.style.background,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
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
                      customerName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: color, fontSize: 18, height: 1.25, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OrderStatusBadge(stage: stage),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                order.snapshotTemplateName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 12),
              _Line(icon: Icons.place_outlined, text: order.ceremonyAddress, color: color, maxLines: 2),
              if (order.ceremonyTime.isNotEmpty) ...[
                const SizedBox(height: 6),
                _Line(icon: Icons.schedule, text: 'Có mặt: ${order.ceremonyTime}', color: color),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.stage, this.onDark = false});

  final OrderStage stage;

  /// Nằm trên nền xanh của đầu màn thì dùng chữ trắng.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final color = onDark ? Colors.white : stage.style.foreground;
    return Container(
      key: const Key('order-status'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Text(
        stage.label,
        style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700),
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
