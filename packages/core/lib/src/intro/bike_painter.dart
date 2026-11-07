import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Xe nét đen theo thiết kế của chủ dự án. Vẽ trên khung 300 x 220.
class BikePainter extends CustomPainter {
  const BikePainter({required this.wheelTurns, required this.speed, this.lineWidth = 5});

  /// Số vòng bánh xe đã quay.
  final double wheelTurns;

  /// Từ 0 đến 1, độ dài các vệt gió phía sau xe.
  final double speed;

  /// Độ dày nét trên khung 300 x 220. Icon ứng dụng cần nét dày hơn.
  final double lineWidth;

  static const aspectRatio = 300 / 220;
  static const _rear = Offset(62, 170);
  static const _front = Offset(246, 170);
  static const _wheelRadius = 42.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300, size.height / 220);

    final line = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = lineWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    _paintWind(canvas);

    final body = Path()
      // Đuôi xe và yên
      ..moveTo(20, 66)
      ..lineTo(104, 92)
      ..cubicTo(104, 62, 128, 68, 158, 68)
      ..cubicTo(176, 68, 186, 78, 190, 90)
      // Khung nối từ bánh sau lên đầu xe
      ..moveTo(_rear.dx + _wheelRadius, _rear.dy)
      ..lineTo(150, _rear.dy)
      ..cubicTo(164, _rear.dy, 162, 158, 164, 146)
      ..cubicTo(170, 106, 208, 92, 240, 88)
      ..cubicTo(268, 84, 268, 62, 262, 46)
      ..cubicTo(256, 30, 246, 20, 236, 14)
      // Phuộc trước
      ..moveTo(222, 102)
      ..lineTo(_front.dx - 8, _front.dy - _wheelRadius);
    canvas.drawPath(body, line);

    _paintWheel(canvas, _rear, line);
    _paintWheel(canvas, _front, line);
  }

  void _paintWheel(Canvas canvas, Offset center, Paint line) {
    canvas.drawCircle(center, _wheelRadius, line);
    if (speed <= 0) return;

    final angle = wheelTurns * 2 * math.pi;
    final spoke = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var index = 0; index < 3; index++) {
      final direction = angle + index * 2 * math.pi / 3;
      final unit = Offset(math.cos(direction), math.sin(direction));
      canvas.drawLine(center + unit * 16, center + unit * 28, spoke);
    }
  }

  void _paintWind(Canvas canvas) {
    if (speed <= 0) return;
    final wind = Paint()
      ..color = Colors.white.withValues(alpha: 0.55 * speed)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final (y, length) in [(120.0, 64.0), (150.0, 92.0), (182.0, 52.0)]) {
      canvas.drawLine(Offset(-16, y), Offset(-16 - length * speed, y), wind);
    }
  }

  @override
  bool shouldRepaint(BikePainter oldDelegate) {
    return oldDelegate.wheelTurns != wheelTurns ||
        oldDelegate.speed != speed ||
        oldDelegate.lineWidth != lineWidth;
  }
}
