import 'package:flutter/material.dart';

import '../../../../data/repositories/delivery_repository.dart';
import 'income_card.dart';

/// Các khoản của tháng. Tổng tháng nằm ở đầu màn.
class MonthSummary extends StatelessWidget {
  const MonthSummary({super.key, required this.summary, required this.money});

  final MonthlyIncomeSummary summary;
  final String Function(int amount) money;

  @override
  Widget build(BuildContext context) {
    return IncomeCard(
      child: Column(
        children: [
          IncomeRow(label: 'Ngày làm', value: '${summary.workingDays}'),
          IncomeRow(label: 'Đơn hàng', value: '${summary.totalOrders}'),
          const Divider(height: 16),
          IncomeRow(label: 'Phí đơn', value: money(summary.totalOrderFee)),
          IncomeRow(label: 'Phí km', value: money(summary.totalDistanceFee)),
          IncomeRow(label: 'Tiền tip', value: money(summary.totalTip)),
        ],
      ),
    );
  }
}
