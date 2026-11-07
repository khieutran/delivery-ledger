import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/men_lam.dart';

import '../../data/order_models.dart';

String formatDay(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String orderWhen(OrderSummary order) => order.ceremonyTime == null
    ? formatDay(order.ceremonyDate)
    : '${formatDay(order.ceremonyDate)} ${order.ceremonyTime}';

/// Ngày âm lịch dưới ngày cúng, vì nghề cúng tính theo lịch âm.
String lunarLabel(DateTime date) => LunarDate.fromSolar(date).label;

/// Con dấu trạng thái đơn: Mới màu lam, Hủy màu son.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status, this.size = 52});

  final String status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cancelled = status == 'CANCELLED';
    return Seal(
      text: cancelled ? 'Hủy' : 'Mới',
      semanticLabel: cancelled ? 'Đã hủy' : 'Đơn mới',
      color: cancelled ? AdminColors.son : AdminColors.lam,
      size: size,
    );
  }
}
