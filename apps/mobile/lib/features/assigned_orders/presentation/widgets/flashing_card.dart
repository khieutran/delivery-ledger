import 'package:flutter/material.dart';

import '../../../../app/app_theme.dart';
import '../../data/late_level.dart';

/// Nền thẻ chớp vàng (gần trễ) hoặc đỏ (trễ) nhịp 0,6 giây mỗi chiều, dưới 3 lần mỗi giây (research R2).
/// Máy bật giảm chuyển động thì đứng yên ở màu giữa.
class FlashingCard extends StatefulWidget {
  const FlashingCard({super.key, required this.kind, required this.builder});

  final LateKind kind;
  final Widget Function(Color background) builder;

  @override
  State<FlashingCard> createState() => _FlashingCardState();
}

class _FlashingCardState extends State<FlashingCard> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );

  WarningColors get _colors => widget.kind == LateKind.late ? WarningColors.late : WarningColors.soon;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant FlashingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still || widget.kind == LateKind.none) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colors;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return widget.builder(colors.still);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => widget.builder(Color.lerp(colors.from, colors.to, _controller.value)!),
    );
  }
}
