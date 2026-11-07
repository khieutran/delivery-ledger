import 'package:flutter/material.dart';

import '../../../../app/app_theme.dart';
import '../../../../core/utils/fee_calculator.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';
import '../../../../shared/formatters.dart';
import 'info_row.dart';

/// Phần đọc được từ tin nhắn, để nhân viên xem lại trước khi lưu.
class OrderPreview extends StatelessWidget {
  const OrderPreview({super.key, required this.order});

  final ParsedOrderData order;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Thông tin đơn',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InfoRow(label: 'Khách hàng', value: order.customerName),
          InfoRow(label: 'Liên hệ', value: order.phoneNumber),
          InfoRow(label: 'Mẫu cúng', value: order.ceremonyType),
          InfoRow(label: 'Gói cúng', value: order.packageName ?? ''),
          InfoRow(label: 'Ngày', value: formatDate(order.ceremonyDate)),
          InfoRow(label: 'Giờ', value: order.ceremonyTime ?? ''),
          InfoRow(label: 'Địa chỉ', value: order.ceremonyAddress),
          InfoRow(label: 'Quà tặng', value: order.gifts ?? ''),
          InfoRow(label: 'Ghi chú', value: order.notes ?? '', valueColor: CourierColors.note),
          InfoRow(label: 'Giá', value: FeeCalculator.formatCurrency(order.totalPrice), valueColor: CourierColors.money),
          InfoRow(
            label: 'Tiền cọc',
            value: FeeCalculator.formatCurrency(order.deposit),
            valueColor: CourierColors.deposit,
          ),
        ],
      ),
    );
  }
}
