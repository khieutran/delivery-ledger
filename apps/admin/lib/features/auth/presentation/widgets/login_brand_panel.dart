import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

const _orange = Color(0xFFFF8C00);

/// Khối thương hiệu của màn đăng nhập, cùng nền với màn mở đầu của app nhân viên.
class LoginBrandPanel extends StatelessWidget {
  const LoginBrandPanel({
    super.key,
    required this.title,
    required this.compact,
    this.large = false,
  });

  final String title;

  /// Chỉ giữ biểu tượng và tên, dùng khi bàn phím đang mở.
  final bool compact;

  /// Cỡ lớn cho màn hình rộng.
  final bool large;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.72],
          colors: [AppPalette.skyTop, AppPalette.skyBottom],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!compact)
            const ExcludeSemantics(child: CustomPaint(painter: _RoutePainter())),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: large ? const EdgeInsets.all(64) : const EdgeInsets.fromLTRB(28, 16, 28, 24),
              child: Align(
                alignment: compact ? Alignment.centerLeft : Alignment.bottomLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.bottomLeft,
                  child: compact ? _CompactBrand(title: title) : _FullBrand(title: title, large: large),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(size * 0.3),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Icon(Icons.two_wheeler, color: Colors.white, size: size * 0.6),
    );
  }
}

class _FullBrand extends StatelessWidget {
  const _FullBrand({required this.title, required this.large});

  final String title;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BrandMark(size: large ? 72 : 56),
        SizedBox(height: large ? 28 : 20),
        Text(
          title,
          style: TextStyle(
            color: Colors.white,
            fontSize: large ? 48 : 34,
            height: 1.15,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Giao đúng hẹn, rõ từng đơn',
          style: TextStyle(color: const Color(0xFFD6E6FB), fontSize: large ? 20 : 16, height: 1.4),
        ),
      ],
    );
  }
}

class _CompactBrand extends StatelessWidget {
  const _CompactBrand({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _BrandMark(size: 40),
        const SizedBox(width: 12),
        Text(
          title,
          style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}

/// Đường giao hàng cách điệu: nét đứt qua các điểm dừng, kết thúc ở điểm đến màu cam.
class _RoutePainter extends CustomPainter {
  const _RoutePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final route = Path()
      ..moveTo(width * 0.12, height * 0.20)
      ..cubicTo(width * 0.42, height * 0.02, width * 0.46, height * 0.42, width * 0.66, height * 0.30)
      ..cubicTo(width * 0.80, height * 0.22, width * 0.78, height * 0.52, width * 0.90, height * 0.50);

    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    final PathMetric metric = route.computeMetrics().first;
    for (double distance = 0; distance < metric.length; distance += 15) {
      canvas.drawPath(metric.extractPath(distance, distance + 7), dash);
    }

    final stop = Paint()..color = Colors.white.withValues(alpha: 0.55);
    for (final fraction in [0.0, 0.42, 0.72]) {
      final tangent = metric.getTangentForOffset(metric.length * fraction);
      if (tangent != null) canvas.drawCircle(tangent.position, 5, stop);
    }

    final end = metric.getTangentForOffset(metric.length)?.position;
    if (end != null) {
      canvas.drawCircle(end, 13, Paint()..color = _orange.withValues(alpha: 0.28));
      canvas.drawCircle(end, 7, Paint()..color = _orange);
    }
  }

  @override
  bool shouldRepaint(_RoutePainter oldDelegate) => false;
}
