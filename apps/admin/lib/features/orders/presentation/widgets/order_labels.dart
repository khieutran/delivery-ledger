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

/// Màu ngọc cho đơn đã liên hệ được khách.
const _jade = Color(0xFF1F6B4F);

/// Con dấu trạng thái đơn, luôn có chữ: Mới, Chia (lam đậm), Gọi (ngọc), Hủy (son).
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status, this.size = 52});

  final String status;
  final double size;

  static const _seals = {
    'NEW': (text: 'Mới', label: 'Đơn mới', color: AdminColors.lam),
    'ASSIGNED': (text: 'Chia', label: 'Đã chia', color: AdminColors.lamDeep),
    'CONTACTED': (text: 'Gọi', label: 'Đã liên hệ', color: _jade),
    'CANCELLED': (text: 'Hủy', label: 'Đã hủy', color: AdminColors.son),
  };

  @override
  Widget build(BuildContext context) {
    final seal = _seals[status] ?? _seals['NEW']!;
    return Seal(text: seal.text, semanticLabel: seal.label, color: seal.color, size: size);
  }
}
