import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/gradient_header.dart';

/// Một ô số trên đầu màn Giao Hàng; [alert] thì nền trắng chữ đỏ (đơn trễ).
class HeaderStat {
  const HeaderStat(this.key, this.label, this.value, {this.alert = false});
  final String key;
  final String label;
  final int value;
  final bool alert;
}

/// Tên app, ngày của tab đang chọn (Đang giao: hôm nay; Chờ liên hệ: ngày mai) và ba số của tab đó.
class OrdersHeader extends StatelessWidget {
  const OrdersHeader({super.key, required this.date, required this.stats});

  final DateTime date;
  final List<HeaderStat> stats;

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
              const Icon(Icons.calendar_today_outlined, size: 18, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                formatDate(date),
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var index = 0; index < stats.length; index++) ...[
                if (index > 0) const SizedBox(width: 8),
                _Stat(key: Key(stats[index].key), stat: stats[index]),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({super.key, required this.stat});

  final HeaderStat stat;

  Color get _color => stat.alert ? CourierColors.end : Colors.white;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: stat.alert ? Colors.white : const Color(0x2EFFFFFF),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text('${stat.value}', style: brandSerif(fontSize: 30, color: _color, height: 1.1)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(stat.label, style: TextStyle(color: _color, fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }
}
