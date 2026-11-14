import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/income_models.dart';
import '../controllers/income_controller.dart';

const _going = Color(0xFF1F78B8);
const _todayRing = Color(0xFFB7791F);

/// Lịch tháng của tab Thu nhập (specs/012 US2, theo thiết kế Thu Nhập Phase 004): tuần bắt đầu thứ Hai; ngày đã chốt
/// ca tô tròn xanh đặc, ngày chỉ có đơn chờ chốt ca viền nét đứt, hôm nay có vòng; bấm ngày có đơn để xem ngày đó.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.days,
    required this.onOpenDay,
  });

  /// Ngày đầu tháng đang xem.
  final DateTime month;
  final DateTime today;

  /// Trạng thái từng ngày có đơn, khóa `YYYY-MM-DD`.
  final Map<String, IncomeDayStatus> days;
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final first = DateTime(month.year, month.month);
    final lead = first.weekday - 1;
    final last = DateTime(month.year, month.month + 1, 0).day;
    final cells = <DateTime>[
      for (var i = lead; i > 0; i--) DateTime(month.year, month.month, 1 - i),
      for (var d = 1; d <= last; d++) DateTime(month.year, month.month, d),
    ];
    while (cells.length % 7 != 0) {
      // Ngày đầu tháng sau (DateTime tự chuyển ngày 31, 32… sang tháng kế).
      cells.add(DateTime(month.year, month.month, cells.length - lead + 1));
    }
    return Column(
      key: const Key('month-calendar'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final label in const ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'])
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppPalette.muted),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var row = 0; row < cells.length; row += 7)
          Row(children: [for (final day in cells.sublist(row, row + 7)) Expanded(child: _cell(day))]),
        const SizedBox(height: 10),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: 14,
          runSpacing: 6,
          children: [
            _Legend(kind: _Mark.closed, label: 'Đã chốt ca'),
            _Legend(kind: _Mark.pending, label: 'Chờ chốt ca'),
            _Legend(kind: _Mark.today, label: 'Hôm nay'),
          ],
        ),
      ],
    );
  }

  Widget _cell(DateTime day) {
    final key = dayKey(day);
    if (day.month != month.month) {
      return SizedBox(
        key: Key('cal-out-$key'),
        height: 44,
        child: Center(
          child: Text('${day.day}', style: const TextStyle(color: Color(0xFFA9B6C2))),
        ),
      );
    }
    final status = days[key];
    final isToday = day == today;
    Widget mark = Text(
      '${day.day}',
      style: TextStyle(
        fontSize: 15,
        fontWeight: status == null ? FontWeight.w400 : FontWeight.w700,
        color: status == IncomeDayStatus.closed
            ? Colors.white
            : status == IncomeDayStatus.pending
            ? _going
            : AppPalette.ink,
      ),
    );
    mark = switch (status) {
      IncomeDayStatus.closed => Container(
        key: Key('cal-closed-$key'),
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: _going, shape: BoxShape.circle),
        child: mark,
      ),
      IncomeDayStatus.pending => CustomPaint(
        key: Key('cal-pending-$key'),
        painter: const _DashedCircle(),
        child: SizedBox(width: 38, height: 38, child: Center(child: mark)),
      ),
      null => SizedBox(width: 38, height: 38, child: Center(child: mark)),
    };
    if (isToday) {
      mark = Container(
        key: const Key('cal-today'),
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _todayRing, width: 2),
        ),
        child: mark,
      );
    }
    final cell = SizedBox(height: 46, child: Center(child: mark));
    return Semantics(
      key: Key('cal-day-$key'),
      button: status != null,
      label: status == null
          ? null
          : '${day.day}/${day.month}, ${status == IncomeDayStatus.closed ? 'đã chốt ca' : 'chờ chốt ca'}',
      child: status == null
          ? cell
          : InkWell(customBorder: const CircleBorder(), onTap: () => onOpenDay(day), child: cell),
    );
  }
}

enum _Mark { closed, pending, today }

class _Legend extends StatelessWidget {
  const _Legend({required this.kind, required this.label});

  final _Mark kind;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      switch (kind) {
        _Mark.closed => Container(
          width: 14,
          height: 14,
          decoration: const BoxDecoration(color: _going, shape: BoxShape.circle),
        ),
        _Mark.pending => const CustomPaint(painter: _DashedCircle(), size: Size(14, 14)),
        _Mark.today => Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _todayRing, width: 2),
          ),
        ),
      },
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12.5, color: AppPalette.muted)),
    ],
  );
}

/// Vòng tròn viền nét đứt, nền xanh nhạt: ngày có đơn hoàn thành chưa chốt ca.
class _DashedCircle extends CustomPainter {
  const _DashedCircle();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 1;
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFEAF3FB));
    final pen = Paint()
      ..color = _going
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const dashes = 14;
    const sweep = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), i * sweep, sweep * 0.55, false, pen);
    }
  }

  @override
  bool shouldRepaint(_DashedCircle oldDelegate) => false;
}
