import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/gradient_header.dart';

/// Tên app, ngày đang xem và số đơn theo trạng thái liên hệ.
class OrdersHeader extends StatelessWidget {
  const OrdersHeader({
    super.key,
    required this.date,
    required this.assigned,
    required this.contacted,
    required this.notReached,
    required this.onPickDate,
  });

  /// Null khi đang xem mọi ngày sắp tới.
  final DateTime? date;
  final int assigned;
  final int contacted;
  final int notReached;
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
                label: Text(
                  date == null ? 'Mọi ngày' : formatDate(date!),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat(key: const Key('stat-assigned'), label: 'Đã chia', value: assigned),
              const SizedBox(width: 8),
              _Stat(key: const Key('stat-contacted'), label: 'Đã liên hệ', value: contacted),
              const SizedBox(width: 8),
              _Stat(key: const Key('stat-not-reached'), label: 'Chưa gọi được', value: notReached),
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
