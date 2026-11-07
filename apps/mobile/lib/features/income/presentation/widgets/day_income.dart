import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../../../data/models/delivery_model.dart';
import '../../../../shared/formatters.dart';
import 'income_card.dart';

/// Các đơn đã giao trong ngày đang chọn.
class DayIncome extends StatelessWidget {
  const DayIncome({
    super.key,
    required this.day,
    required this.deliveries,
    required this.total,
    required this.money,
    required this.onClose,
  });

  final DateTime day;
  final List<DeliveryModel> deliveries;
  final int? total;
  final String Function(int amount) money;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return IncomeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Ngày ${formatDate(day)}', style: brandSerif(fontSize: 24, color: AppPalette.ink)),
              ),
              IconButton(tooltip: 'Đóng', icon: const Icon(Icons.close), onPressed: onClose),
            ],
          ),
          if (deliveries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Không có đơn giao trong ngày này', style: TextStyle(fontSize: 15, color: AppPalette.muted)),
            )
          else
            for (final delivery in deliveries) _DeliveryRow(delivery: delivery, money: money),
          if (total != null && deliveries.isNotEmpty) ...[
            const Divider(height: 20),
            Row(
              key: const Key('day-total'),
              children: [
                const Expanded(
                  child: Text('Tổng ngày', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                Text(
                  money(total!),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: CourierColors.money),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DeliveryRow extends StatelessWidget {
  const _DeliveryRow({required this.delivery, required this.money});

  final DeliveryModel delivery;
  final String Function(int amount) money;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: OrderStatusStyle.pending.background,
            child: Text(
              '${delivery.orderSequence}',
              style: const TextStyle(color: AppPalette.ink, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  delivery.snapshotCustomerName ?? 'Khách hàng',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppPalette.ink),
                ),
                Text(
                  delivery.snapshotTemplateName ?? '',
                  style: const TextStyle(fontSize: 14, color: AppPalette.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                money(delivery.totalIncome),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppPalette.ink),
              ),
              Text(
                '${delivery.distanceKm.toStringAsFixed(1)} km',
                style: const TextStyle(fontSize: 13, color: AppPalette.muted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
