import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/order_models.dart';

String formatDay(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String orderWhen(OrderSummary order) => order.ceremonyTime == null
    ? formatDay(order.ceremonyDate)
    : '${formatDay(order.ceremonyDate)} ${order.ceremonyTime}';

/// Nhãn trạng thái đơn, luôn có chữ.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final cancelled = status == 'CANCELLED';
    final color = cancelled ? AppPalette.muted : AppPalette.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        cancelled ? 'Đã hủy' : 'Mới',
        style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }
}
