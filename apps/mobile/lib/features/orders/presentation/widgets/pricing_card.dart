import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../../../core/utils/fee_calculator.dart';
import 'info_row.dart';

/// Tiền của đơn. Đơn còn mở thì nhập km và tip, đơn đã giao chỉ đọc.
class PricingCard extends StatelessWidget {
  const PricingCard({
    super.key,
    required this.editable,
    required this.sequence,
    required this.distanceKm,
    required this.tip,
    required this.distanceController,
    required this.tipController,
    required this.distanceError,
    required this.onChanged,
  });

  final bool editable;
  final int sequence;
  final double distanceKm;
  final int tip;
  final TextEditingController distanceController;
  final TextEditingController tipController;
  final String? distanceError;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final orderFee = FeeCalculator.calculateOrderFee(sequence);
    final distanceFee = FeeCalculator.calculateDistanceFee(distanceKm);
    return SectionCard(
      title: 'Thu nhập đơn',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Amount(
            label: 'Tiền đơn (${sequence == 1 ? 'đơn đầu' : 'đơn #$sequence'})',
            value: FeeCalculator.formatCurrency(orderFee),
          ),
          if (editable) ...[
            const SizedBox(height: 10),
            TextField(
              key: const Key('order-km'),
              controller: distanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => onChanged(),
              decoration: InputDecoration(labelText: 'Số km', suffixText: 'km', errorText: distanceError),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('order-tip'),
              controller: tipController,
              keyboardType: TextInputType.number,
              onChanged: (_) => onChanged(),
              decoration: const InputDecoration(labelText: 'Tiền tip (nếu có)', suffixText: 'đ'),
            ),
            const SizedBox(height: 10),
          ],
          _Amount(
            label: editable ? 'Tiền km' : 'Tiền km (${FeeCalculator.formatDistance(distanceKm)})',
            value: FeeCalculator.formatCurrency(distanceFee),
          ),
          if (!editable) _Amount(label: 'Tiền tip', value: FeeCalculator.formatCurrency(tip)),
          const Divider(height: 20),
          Row(
            key: const Key('order-total'),
            children: [
              const Expanded(
                child: Text(
                  'Tổng',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppPalette.ink),
                ),
              ),
              Expanded(
                flex: 3,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    FeeCalculator.formatCurrency(orderFee + distanceFee + tip),
                    style: brandSerif(fontSize: 30, color: CourierColors.money),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 15, color: AppPalette.muted)),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppPalette.ink),
          ),
        ],
      ),
    );
  }
}
