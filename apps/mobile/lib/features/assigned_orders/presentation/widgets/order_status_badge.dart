import 'package:flutter/material.dart';

import '../../../../app/app_theme.dart';

/// Màu thẻ theo trạng thái, cùng bộ màu đã duyệt ở đợt làm mới app: Đã chia nhạt, Đã liên hệ xanh đậm.
OrderStatusStyle orderStatusStyle(String status) =>
    status == 'CONTACTED' ? OrderStatusStyle.shipping : OrderStatusStyle.pending;

String orderStatusLabel(String status) => switch (status) {
  'CONTACTED' => 'Đã liên hệ',
  'ON_THE_WAY' => 'Đang giao',
  'ARRIVED' => 'Đã tới',
  'COMPLETED' => 'Hoàn thành',
  _ => 'Đã chia',
};

/// Nhãn trạng thái viền tròn, luôn có chữ.
class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status, this.onDark = false});

  final String status;

  /// Nằm trên nền xanh của đầu màn thì dùng chữ trắng.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final color = onDark ? Colors.white : orderStatusStyle(status).foreground;
    return Container(
      key: const Key('order-status'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Text(
        orderStatusLabel(status),
        style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );
  }
}
