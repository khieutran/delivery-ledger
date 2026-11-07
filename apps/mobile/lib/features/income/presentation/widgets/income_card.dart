import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Thẻ trắng của màn thu nhập.
class IncomeCard extends StatelessWidget {
  const IncomeCard({super.key, required this.child, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: padding,
      decoration: BoxDecoration(color: AppPalette.surface, borderRadius: BorderRadius.circular(18)),
      child: child,
    );
  }
}

/// Dòng nhãn bên trái, giá trị bên phải.
class IncomeRow extends StatelessWidget {
  const IncomeRow({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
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
