import 'package:flutter/material.dart';

/// Thẻ vừa xuất hiện sau một lần tải (đơn mới được chia): mờ dần và giãn ra trong 200 ms thay vì bật ra
/// (specs/010-ui-polish R4). Chỉ chạy một lần lúc gắn vào cây; [animate] false hoặc giảm chuyển động thì hiện ngay.
class AppearOnce extends StatefulWidget {
  const AppearOnce({super.key, required this.animate, required this.child});

  final bool animate;
  final Widget child;

  @override
  State<AppearOnce> createState() => _AppearOnceState();
}

class _AppearOnceState extends State<AppearOnce> with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_controller != null || !widget.animate || still) return;
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 200))..forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return widget.child;
    final curve = CurvedAnimation(parent: controller, curve: Curves.easeOutCubic);
    return SizeTransition(
      sizeFactor: curve,
      axisAlignment: -1,
      child: FadeTransition(opacity: curve, child: widget.child),
    );
  }
}
