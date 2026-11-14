import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/gradient_header.dart';
import '../../../shift/presentation/controllers/shift_controller.dart';
import '../../data/income_models.dart';
import '../controllers/income_controller.dart';
import '../widgets/day_view.dart';
import '../widgets/month_view.dart';

enum _Sub { day, month }

/// Tab Thu nhập (specs/012, bản mẫu `mock/thu-nhap.html`): đầu màn là công của ngày hoặc tháng đang xem,
/// hai tab con Ngày và Tháng.
class IncomeScreen extends StatefulWidget {
  const IncomeScreen({super.key, required this.controller, this.shift, this.unsent});

  final IncomeController controller;

  /// Ca làm (Phase 6), cho khối Ca đang mở và nút Chốt ca ở tab con Ngày của hôm nay.
  final ShiftController? shift;

  /// Đơn đã bấm hoàn thành trên máy mà chưa gửi.
  final List<UnsentIncome> Function()? unsent;

  @override
  State<IncomeScreen> createState() => _IncomeScreenState();
}

class _IncomeScreenState extends State<IncomeScreen> {
  _Sub _sub = _Sub.day;

  IncomeController get _income => widget.controller;

  Future<void> _pull() async {
    await Future.wait([_income.refresh(), if (widget.shift case final shift?) shift.load()]);
  }

  @override
  Widget build(BuildContext context) {
    final shift = widget.shift;
    return ListenableBuilder(
      listenable: Listenable.merge([_income, ?shift]),
      builder: (context, _) => Column(
        key: const Key('income-screen'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SegmentedButton<_Sub>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: _Sub.day,
                  label: Text('Ngày', key: Key('income-day')),
                ),
                ButtonSegment(
                  value: _Sub.month,
                  label: Text('Tháng', key: Key('income-month')),
                ),
              ],
              selected: {_sub},
              onSelectionChanged: (value) => setState(() => _sub = value.first),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _pull,
              child: _sub == _Sub.day
                  ? DayView(controller: _income, shift: shift, unsent: widget.unsent)
                  : MonthView(controller: _income, onOpenDay: _openDay),
            ),
          ),
        ],
      ),
    );
  }

  /// Bấm một ngày trên lịch hoặc một ca ở tab Tháng: sang tab Ngày của ngày đó.
  void _openDay(DateTime day) {
    setState(() => _sub = _Sub.day);
    _income.openDay(day);
  }

  Widget _header() => _sub == _Sub.day ? _dayHeader() : _monthHeader();

  Widget _monthHeader() {
    final selected = _income.selectedMonth;
    final today = _income.today;
    return GradientHeader(
      child: Column(
        key: const Key('income-hero'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('THU NHẬP', style: brandSerif(fontSize: 30, color: Colors.white)),
                ),
              ),
              PopupMenuButton<int>(
                key: const Key('income-year'),
                tooltip: 'Chọn năm',
                onSelected: (year) => _income.openMonth(year, year == today.year ? today.month : 12),
                itemBuilder: (context) => [
                  for (final year in [today.year, today.year - 1]) PopupMenuItem(value: year, child: Text('$year')),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${selected.year}',
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const Icon(Icons.arrow_drop_down, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Tổng tháng ${selected.month}', style: const TextStyle(color: Colors.white70, fontSize: 13.5)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(Vnd.format(_income.month?.wageVnd ?? 0), style: brandSerif(fontSize: 40, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _dayHeader() {
    final day = _income.day;
    final selected = _income.selectedDay;
    final pending = day?.pending == true || (_income.isToday && (widget.unsent?.call().isNotEmpty ?? false));
    final label = _income.isToday ? 'Công hôm nay' : 'Công ngày ${formatDate(selected).substring(0, 5)}';
    return GradientHeader(
      child: Column(
        key: const Key('income-hero'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('THU NHẬP', style: brandSerif(fontSize: 30, color: Colors.white)),
                ),
              ),
              const Icon(Icons.calendar_today_outlined, size: 18, color: Colors.white),
              const SizedBox(width: 6),
              Text(
                formatDate(selected),
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(pending ? '$label · chờ chốt ca' : label, style: const TextStyle(color: Colors.white70, fontSize: 13.5)),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(Vnd.format(day?.wageVnd ?? 0), style: brandSerif(fontSize: 40, color: Colors.white)),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${day?.orders.length ?? 0} đơn hoàn thành',
                  textAlign: TextAlign.end,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
