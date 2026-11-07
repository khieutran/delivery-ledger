import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/gradient_header.dart';

/// Tên app, ngày đang xem và số đơn theo trạng thái.
class DayHeader extends StatelessWidget {
  const DayHeader({
    super.key,
    required this.date,
    required this.done,
    required this.shipping,
    required this.pending,
    required this.onPickDate,
  });

  final DateTime date;
  final int done;
  final int shipping;
  final int pending;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    return GradientHeader(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('SỔ GIAO HÀNG', style: brandSerif(fontSize: 30, color: Colors.white)),
                ),
              ),
              TextButton.icon(
                key: const Key('day-picker'),
                onPressed: onPickDate,
                style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(44, 44)),
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(formatDate(date), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat(key: const Key('stat-done'), label: 'Đã giao', value: done),
              const SizedBox(width: 8),
              _Stat(key: const Key('stat-shipping'), label: 'Đang giao', value: shipping),
              const SizedBox(width: 8),
              _Stat(key: const Key('stat-pending'), label: 'Chờ giao', value: pending),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({super.key, required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(color: const Color(0x2EFFFFFF), borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text('$value', style: brandSerif(fontSize: 30, color: Colors.white, height: 1.1)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }
}
