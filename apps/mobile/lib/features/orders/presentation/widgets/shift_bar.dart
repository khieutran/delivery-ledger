import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';

/// Nút bắt đầu hoặc kết thúc ca. Đang có đơn chạy thì chỉ còn nút kết thúc.
class ShiftBar extends StatelessWidget {
  const ShiftBar({
    super.key,
    required this.shipping,
    required this.pending,
    required this.onStart,
    required this.onEnd,
  });

  final int shipping;
  final int pending;
  final VoidCallback onStart;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final Widget button;
    if (shipping > 0) {
      button = FilledButton.icon(
        key: const Key('shift-end'),
        onPressed: onEnd,
        style: FilledButton.styleFrom(backgroundColor: CourierColors.end),
        icon: const Icon(Icons.flag_outlined),
        label: const Text('Kết thúc'),
      );
    } else if (pending > 0) {
      button = FilledButton.icon(
        key: const Key('shift-start'),
        onPressed: onStart,
        style: FilledButton.styleFrom(backgroundColor: CourierColors.start),
        icon: const Icon(Icons.play_arrow_rounded),
        label: const Text('Bắt đầu giao'),
      );
    } else {
      return const SizedBox.shrink();
    }
    return ColoredBox(
      color: AppPalette.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: SizedBox(width: double.infinity, child: button),
      ),
    );
  }
}
