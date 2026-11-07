import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../app/admin_theme.dart';

/// Con dấu tròn nghiêng như hiệu đề dưới đáy bát.
class Seal extends StatelessWidget {
  const Seal({super.key, required this.text, required this.semanticLabel, required this.color, this.size = 52});

  final String text;
  final String semanticLabel;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      excludeSemantics: true,
      child: Transform.rotate(
        angle: -8 * math.pi / 180,
        child: Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: color),
          ),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0x88FFFFFF),
              border: Border.all(color: color, width: 1.4),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  text,
                  style: brandSerif(fontSize: size * 0.33, color: color),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum MamKind {
  dayThang('Mâm đầy tháng'),
  thoiNoi('Mâm thôi nôi'),
  thanTai('Mâm thần tài'),
  nhaMoi('Mâm nhà mới'),
  xe('Mâm cúng xe'),
  chung('Mâm cúng');

  const MamKind(this.label);

  final String label;
}

String _plain(String value) {
  const accented = 'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
  const plain = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';
  var text = value.toLowerCase();
  for (var i = 0; i < accented.length; i++) {
    text = text.replaceAll(accented[i], plain[i]);
  }
  return text;
}

MamKind? _kindOf(String text) {
  final value = _plain(text);
  if (value.contains('xe')) return MamKind.xe;
  if (value.contains('than tai')) return MamKind.thanTai;
  if (value.contains('nha moi')) return MamKind.nhaMoi;
  if (value.contains('thoi noi')) return MamKind.thoiNoi;
  if (value.contains('day thang') || value.contains('mu')) return MamKind.dayThang;
  return null;
}

/// Hình mâm cúng theo mẫu, không rõ mẫu thì theo tên gói.
MamKind mamKindFor({required String templateName, required String packageName}) {
  return _kindOf(templateName) ?? _kindOf(packageName) ?? MamKind.chung;
}

/// Mâm cúng vẽ một nét nhìn từ trên xuống, nét lam như họa tiết gốm.
class MamIcon extends StatelessWidget {
  const MamIcon({super.key, required this.kind, this.size = 34, this.color = AdminColors.lam});

  final MamKind kind;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: kind.label,
      image: true,
      child: CustomPaint(size: Size.square(size), painter: _MamPainter(kind, color)),
    );
  }
}

class _MamPainter extends CustomPainter {
  const _MamPainter(this.kind, this.color);

  final MamKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const center = Offset(20, 20);
    canvas.drawCircle(center, 17, pen);
    switch (kind) {
      case MamKind.dayThang:
        canvas.drawCircle(const Offset(13, 15), 4, pen);
        canvas.drawCircle(const Offset(27, 15), 4, pen);
        canvas.drawOval(Rect.fromCenter(center: const Offset(20, 26), width: 14, height: 8), pen);
      case MamKind.thoiNoi:
        canvas.drawCircle(center, 5, pen);
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4;
          final direction = Offset(math.cos(angle), math.sin(angle));
          canvas.drawLine(center + direction * 8, center + direction * 12, pen);
        }
      case MamKind.thanTai:
        canvas.drawLine(const Offset(11, 25), const Offset(29, 25), pen);
        canvas.drawPath(
          Path()
            ..moveTo(14, 25)
            ..cubicTo(14, 18, 16.5, 14, 20, 14)
            ..cubicTo(23.5, 14, 26, 18, 26, 25),
          pen,
        );
        canvas.drawCircle(const Offset(20, 10), 2, pen);
      case MamKind.nhaMoi:
        canvas.drawPath(
          Path()
            ..moveTo(11, 21)
            ..lineTo(20, 13)
            ..lineTo(29, 21),
          pen,
        );
        canvas.drawPath(
          Path()
            ..moveTo(14, 19)
            ..lineTo(14, 27)
            ..lineTo(26, 27)
            ..lineTo(26, 19),
          pen,
        );
      case MamKind.xe:
        canvas.drawCircle(const Offset(13, 24), 3.6, pen);
        canvas.drawCircle(const Offset(27, 24), 3.6, pen);
        canvas.drawPath(
          Path()
            ..moveTo(16.6, 24)
            ..lineTo(21.6, 24)
            ..lineTo(24.6, 18)
            ..lineTo(27.6, 18)
            ..moveTo(18, 18)
            ..lineTo(22, 18),
          pen,
        );
      case MamKind.chung:
        canvas.drawCircle(center, 13, pen..strokeWidth = 0.8);
        canvas.drawCircle(const Offset(15, 17), 3, pen..strokeWidth = 1.3);
        canvas.drawCircle(const Offset(25, 17), 3, pen);
        canvas.drawCircle(const Offset(20, 25), 3, pen);
    }
  }

  @override
  bool shouldRepaint(_MamPainter oldDelegate) => oldDelegate.kind != kind || oldDelegate.color != color;
}

/// Khung viền chỉ lam đôi như vành đĩa gốm, thay cho thẻ trắng đổ bóng.
class DoubleRuleFrame extends StatelessWidget {
  const DoubleRuleFrame({
    super.key,
    required this.child,
    this.title,
    this.action,
    this.padding = const EdgeInsets.all(18),
  });

  final String? title;
  final Widget? action;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final frame = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(border: Border.all(color: AdminColors.lam)),
      child: Container(
        decoration: BoxDecoration(
          color: AdminColors.menPaper,
          border: Border.all(color: AdminColors.lam),
        ),
        padding: padding,
        child: child,
      ),
    );
    if (title == null) return frame;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 10),
          child: Row(
            children: [
              Expanded(
                child: Text(title!, style: brandSerif(fontSize: 32, color: AdminColors.lamDeep)),
              ),
              ?action,
            ],
          ),
        ),
        frame,
      ],
    );
  }
}

/// Dải sóng nước mảnh như băng họa tiết quanh thân lọ gốm.
class WaveDivider extends StatelessWidget {
  const WaveDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        height: 14,
        width: double.infinity,
        child: CustomPaint(painter: _WavePainter()),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = AdminColors.lam.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final (y, width) in [(9.0, 1.2), (13.0, 0.8)]) {
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x < size.width; x += 40) {
        path
          ..quadraticBezierTo(x + 10, y - 8, x + 20, y)
          ..quadraticBezierTo(x + 30, y + 8, x + 40, y);
      }
      canvas.drawPath(path, pen..strokeWidth = width);
    }
  }

  @override
  bool shouldRepaint(_WavePainter oldDelegate) => false;
}

/// Băng cánh sen dọc mép thanh bên, như viền miệng bát hương.
class LotusBand extends StatelessWidget {
  const LotusBand({super.key});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(painter: _LotusBandPainter(), size: const Size(18, double.infinity)),
    );
  }
}

class _LotusBandPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final outer = Paint()
      ..color = AdminColors.men.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final inner = Paint()
      ..color = AdminColors.men.withValues(alpha: 0.38)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var y = 0.0; y < size.height; y += 30) {
      canvas.drawPath(
        Path()
          ..moveTo(18, y + 2)
          ..cubicTo(6, y + 4, 2, y + 10, 2, y + 15)
          ..cubicTo(2, y + 20, 6, y + 26, 18, y + 28),
        outer,
      );
      canvas.drawPath(
        Path()
          ..moveTo(18, y + 8)
          ..cubicTo(11, y + 9, 8, y + 12, 8, y + 15)
          ..cubicTo(8, y + 18, 11, y + 21, 18, y + 22),
        inner,
      );
    }
  }

  @override
  bool shouldRepaint(_LotusBandPainter oldDelegate) => false;
}

/// Nền men ngà có vân rạn và một bông sen lam lớn mờ ở góc dưới phải, đứng yên khi nội dung cuộn.
class MenLamBackground extends StatelessWidget {
  const MenLamBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AdminColors.men),
        const ExcludeSemantics(
          child: RepaintBoundary(child: CustomPaint(painter: _CracklePainter())),
        ),
        Positioned(
          right: -60,
          bottom: -70,
          child: ExcludeSemantics(
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.07,
                child: CustomPaint(size: const Size(520, 520), painter: _LotusPainter()),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _CracklePainter extends CustomPainter {
  const _CracklePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = AdminColors.lam.withValues(alpha: 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    const tile = 360.0;
    final random = math.Random(7);
    final lines = <Path>[];
    for (var i = 0; i < 26; i++) {
      var point = Offset(random.nextDouble() * tile, random.nextDouble() * tile);
      final path = Path()..moveTo(point.dx, point.dy);
      for (var step = 0; step < 6; step++) {
        point += Offset((random.nextDouble() - 0.5) * 70, (random.nextDouble() - 0.5) * 70);
        path.lineTo(point.dx, point.dy);
      }
      lines.add(path);
    }
    for (var x = 0.0; x < size.width; x += tile) {
      for (var y = 0.0; y < size.height; y += tile) {
        for (final line in lines) {
          canvas.drawPath(line.shift(Offset(x, y)), pen);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_CracklePainter oldDelegate) => false;
}

class _LotusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 400);
    final pen = Paint()
      ..color = AdminColors.lam
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    const base = Offset(200, 300);
    for (final (angle, height, width) in [
      (0.0, 150.0, 70.0),
      (-28.0, 140.0, 62.0),
      (28.0, 140.0, 62.0),
      (-56.0, 120.0, 54.0),
      (56.0, 120.0, 54.0),
      (-82.0, 95.0, 46.0),
      (82.0, 95.0, 46.0),
    ]) {
      canvas.save();
      canvas.translate(base.dx, base.dy);
      canvas.rotate(angle * math.pi / 180);
      canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..cubicTo(-width, -height * 0.55, -width * 0.4, -height, 0, -height * 1.15)
          ..cubicTo(width * 0.4, -height, width, -height * 0.55, 0, 0),
        pen,
      );
      canvas.restore();
    }
    canvas.drawPath(
      Path()
        ..moveTo(60, 330)
        ..quadraticBezierTo(200, 290, 340, 330),
      pen,
    );
    canvas.drawPath(
      Path()
        ..moveTo(90, 352)
        ..quadraticBezierTo(200, 318, 310, 352),
      pen..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_LotusPainter oldDelegate) => false;
}
