import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Phần thời gian tối đa một mảnh đứng chờ trước khi rời đi.
const tearMaxDelay = 0.4;

const _targetColumnWidth = 75.0;
const _minColumns = 4;
const _maxColumns = 9;
const _goldenRatio = 0.6180339887;
const _travel = 0.8;
const _maxSpin = 0.12;
const _maxDrift = 0.03;

/// Một mảnh giấy xé: hình dạng, mép rách và cách nó rời màn hình.
class TearPiece {
  const TearPiece({
    required this.shape,
    required this.edge,
    required this.direction,
    required this.delay,
    required this.spin,
    required this.drift,
  });

  final Path shape;

  /// Chỉ gồm các cạnh rách, không gồm cạnh trùng mép màn hình.
  final Path edge;

  /// -1 bay lên, 1 bay xuống.
  final int direction;
  final double delay;
  final double spin;
  final double drift;
}

/// Xé màn hình theo đường răng cưa ở giữa, hai bên chia cột lệch nhau.
///
/// Cùng kích thước luôn ra cùng một kết quả.
List<TearPiece> tearPieces(Size size) {
  final random = math.Random(2026);
  final columns = (size.width / _targetColumnWidth).round().clamp(_minColumns, _maxColumns);
  final columnWidth = size.width / columns;
  final tear = _Tear.generate(size, random);

  final top = _row(
    size: size,
    tear: tear,
    random: random,
    outerY: 0,
    direction: -1,
    seams: [for (var i = 1; i < columns; i++) i * columnWidth],
    columnWidth: columnWidth,
  );
  final bottom = _row(
    size: size,
    tear: tear,
    random: random,
    outerY: size.height,
    direction: 1,
    seams: [for (var i = 1; i <= columns; i++) (i - 0.5) * columnWidth],
    columnWidth: columnWidth,
  );

  var index = 0;
  return [
    for (final piece in [...top, ...bottom])
      TearPiece(
        shape: piece.shape,
        edge: piece.edge,
        direction: piece.direction,
        delay: (++index * _goldenRatio) % 1 * tearMaxDelay,
        spin: piece.spin,
        drift: piece.drift,
      ),
  ];
}

List<TearPiece> _row({
  required Size size,
  required _Tear tear,
  required math.Random random,
  required double outerY,
  required int direction,
  required List<double> seams,
  required double columnWidth,
}) {
  final inner = [
    for (final x in seams) tear.seam(x: x, outerY: outerY, columnWidth: columnWidth, random: random),
  ];
  final boundaries = [
    [Offset(0, outerY), Offset(0, tear.yAt(0))],
    ...inner,
    [Offset(size.width, outerY), Offset(size.width, tear.yAt(size.width))],
  ];

  return [
    for (var i = 0; i + 1 < boundaries.length; i++)
      _piece(
        left: boundaries[i],
        right: boundaries[i + 1],
        tear: tear,
        tornLeft: i > 0,
        tornRight: i + 2 < boundaries.length,
        direction: direction,
        spin: (random.nextDouble() * 2 - 1) * _maxSpin,
        drift: (random.nextDouble() * 2 - 1) * _maxDrift * size.width,
      ),
  ];
}

TearPiece _piece({
  required List<Offset> left,
  required List<Offset> right,
  required _Tear tear,
  required bool tornLeft,
  required bool tornRight,
  required int direction,
  required double spin,
  required double drift,
}) {
  final along = tear.between(left.last.dx, right.last.dx);
  final rightUp = right.reversed.toList();

  final edgePoints = [if (tornLeft) ...left, ...along, if (tornRight) ...rightUp];
  return TearPiece(
    shape: Path()..addPolygon([...left, ...along, ...rightUp], true),
    edge: Path()..addPolygon(edgePoints, false),
    direction: direction,
    delay: 0,
    spin: spin,
    drift: drift,
  );
}

/// Đường rách ngang giữa màn hình.
class _Tear {
  const _Tear(this.points);

  factory _Tear.generate(Size size, math.Random random) {
    final middle = size.height / 2;
    final wanderLimit = size.height * 0.035;
    var wander = 0.0;
    var x = 0.0;
    final points = <Offset>[];
    while (x < size.width) {
      wander = (wander + (random.nextDouble() * 2 - 1) * 12).clamp(-wanderLimit, wanderLimit);
      points.add(Offset(x, middle + wander + (random.nextDouble() * 2 - 1) * 9));
      x += 10 + random.nextDouble() * 18;
    }
    points.add(Offset(size.width, middle + wander));
    return _Tear(points);
  }

  final List<Offset> points;

  double yAt(double x) {
    for (var i = 1; i < points.length; i++) {
      final start = points[i - 1];
      final end = points[i];
      if (x <= end.dx) {
        return start.dy + (end.dy - start.dy) * (x - start.dx) / (end.dx - start.dx);
      }
    }
    return points.last.dy;
  }

  List<Offset> between(double startX, double endX) {
    return [
      Offset(startX, yAt(startX)),
      ...points.where((point) => point.dx > startX && point.dx < endX),
      Offset(endX, yAt(endX)),
    ];
  }

  /// Đường rách dọc từ mép màn hình tới đường rách ngang.
  List<Offset> seam({
    required double x,
    required double outerY,
    required double columnWidth,
    required math.Random random,
  }) {
    final slant = (random.nextDouble() * 2 - 1) * columnWidth * 0.15;
    final endX = x + slant;
    final endY = yAt(endX);
    final length = (endY - outerY).abs();
    final points = <Offset>[Offset(x, outerY)];
    var travelled = 16 + random.nextDouble() * 24;
    while (travelled < length - 12) {
      final ratio = travelled / length;
      final jitter = (random.nextDouble() * 2 - 1) * 7;
      points.add(Offset(x + slant * ratio + jitter, outerY + (endY - outerY) * ratio));
      travelled += 14 + random.nextDouble() * 26;
    }
    return points..add(Offset(endX, endY));
  }
}

/// Vẽ một mảnh tại thời điểm [progress] của cả hoạt ảnh, từ 0 tới 1.
class TearPieceView extends StatelessWidget {
  const TearPieceView({
    super.key,
    required this.piece,
    required this.size,
    required this.progress,
    required this.child,
  });

  final TearPiece piece;
  final Size size;
  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final local = ((progress - piece.delay) / (1 - tearMaxDelay)).clamp(0.0, 1.0);
    final moved = Curves.easeInCubic.transform(local);
    final center = piece.shape.getBounds().center;
    final transform = Matrix4.identity()
      ..translateByDouble(
        center.dx + piece.drift * moved,
        center.dy + piece.direction * size.height * _travel * moved,
        0,
        1,
      )
      ..rotateZ(piece.spin * moved)
      ..translateByDouble(-center.dx, -center.dy, 0, 1);

    return Transform(
      key: const Key('intro-tear-piece'),
      transform: transform,
      child: RepaintBoundary(
        child: CustomPaint(
          foregroundPainter: _TornEdgePainter(piece.edge),
          child: ClipPath(clipper: _PieceClipper(piece.shape), child: child),
        ),
      ),
    );
  }
}

class _PieceClipper extends CustomClipper<Path> {
  const _PieceClipper(this.shape);

  final Path shape;

  @override
  Path getClip(Size size) => shape;

  @override
  bool shouldReclip(_PieceClipper oldClipper) => oldClipper.shape != shape;
}

class _TornEdgePainter extends CustomPainter {
  const _TornEdgePainter(this.edge);

  final Path edge;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      edge,
      stroke
        ..color = AppPalette.tearShadow
        ..strokeWidth = 6,
    );
    canvas.drawPath(
      edge,
      stroke
        ..color = AppPalette.paperEdge
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_TornEdgePainter oldDelegate) => oldDelegate.edge != edge;
}
