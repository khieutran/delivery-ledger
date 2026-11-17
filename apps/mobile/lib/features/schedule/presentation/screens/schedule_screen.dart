import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../../../shared/widgets/sub_header.dart';
import '../../data/schedule_models.dart';
import '../controllers/schedule_controller.dart';

const _weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

DateTime _date(String day) => DateTime.parse('${day}T00:00:00Z');
String _dayMonth(String day) => '${_date(day).day}/${_date(day).month}';
String _weekLabel(String start) =>
    '${_dayMonth(start)}–${_dayMonth(_date(start).add(const Duration(days: 6)).toIso8601String().substring(0, 10))}';

/// Lịch làm việc của nhân viên (specs/014 US1, contracts/ui.md).
class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key, required this.controller, this.initialWeek});

  final ScheduleController controller;

  /// Mở thẳng một tuần (từ thông báo đẩy); không có thì tuần sau.
  final String? initialWeek;

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final _notes = <String, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await widget.controller.load();
      final initial = widget.initialWeek;
      if (initial != null && initial != widget.controller.nextWeekStart && mounted) {
        await widget.controller.select(initial);
      }
    });
  }

  @override
  void dispose() {
    for (final note in _notes.values) {
      note.dispose();
    }
    super.dispose();
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  TextEditingController _note(ScheduleDay day) {
    final note = _notes.putIfAbsent(day.date, () => TextEditingController(text: day.note));
    if (note.text != day.note) note.text = day.note;
    return note;
  }

  Future<void> _send() async => _toast(await widget.controller.send());

  Widget _weekTab(String key, String label, String? start, bool selected) => Expanded(
    child: Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        key: Key(key),
        borderRadius: BorderRadius.circular(12),
        onTap: start == null || selected ? null : () => widget.controller.select(start),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFD9E2F8) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            start == null ? label : '$label\n${_weekLabel(start)}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: AppPalette.ink,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _shift(ScheduleDay day, Shift shift, bool locked) {
    final on = shift == Shift.morning ? day.morning : day.afternoon;
    final orders = shift == Shift.morning ? day.morningOrders : day.afternoonOrders;
    final title = shift == Shift.morning ? 'Ca sáng' : 'Ca chiều';
    final hint = orders.isNotEmpty ? 'đã có đơn' : (shift == Shift.morning ? 'trước 12:00' : 'từ 12:00');
    return Expanded(
      child: Semantics(
        button: true,
        toggled: on,
        label: '$title ${_dayMonth(day.date)}',
        excludeSemantics: true,
        child: Material(
          color: on ? AppPalette.skyBottom : AppPalette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: on ? AppPalette.skyBottom : const Color(0xFFD5E3EE), width: 1.5),
          ),
          child: InkWell(
            key: Key('shift-${day.date}-${shift.name}'),
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              final message = widget.controller.toggle(day.date, shift);
              if (message != null) _toast(message);
            },
            child: Opacity(
              opacity: locked ? 0.7 : 1,
              child: Stack(
                children: [
                  Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                            color: on ? Colors.white : AppPalette.ink,
                          ),
                        ),
                        Text(
                          hint,
                          style: TextStyle(fontSize: 12, color: on ? const Color(0xFFD8E6F2) : AppPalette.muted),
                        ),
                      ],
                    ),
                  ),
                  if (orders.isNotEmpty)
                    Positioned(
                      top: 7,
                      right: 9,
                      child: Container(
                        key: Key('shift-${day.date}-${shift.name}-orders'),
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: Color(0xFFF2C46D), shape: BoxShape.circle),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _day(ScheduleDay day) {
    final controller = widget.controller;
    final locked = controller.isLocked(day);
    final weekday = _weekdays[_date(day.date).weekday - 1];
    final previous = _date(day.date).subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);
    return Container(
      key: Key('schedule-day-${day.date}'),
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
        color: locked ? const Color(0xFFF6F8FA) : AppPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD5E3EE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 2,
            children: [
              Text(
                '$weekday ${_dayMonth(day.date)}',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              locked
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.lock_outline, size: 15, color: AppPalette.noticeText),
                        SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            'Đã khóa · muốn đổi, báo quản lý',
                            style: TextStyle(fontSize: 12.5, color: AppPalette.noticeText),
                          ),
                        ),
                      ],
                    )
                  : Text(
                      'Đổi được tới 12:00 ${_dayMonth(previous)}',
                      style: const TextStyle(fontSize: 12.5, color: AppPalette.muted),
                    ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _shift(day, Shift.morning, locked),
              const SizedBox(width: 8),
              _shift(day, Shift.afternoon, locked),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            key: Key('note-${day.date}'),
            controller: _note(day),
            enabled: !locked,
            maxLength: 200,
            onChanged: (value) => controller.setNote(day.date, value.trim()),
            decoration: InputDecoration(
              hintText: locked ? '' : 'Ghi chú (không bắt buộc)',
              counterText: '',
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }

  /// Nút Gửi nằm ở thanh đáy để thông báo nhỏ hiện phía trên, không che nút.
  Widget? _sendBar() {
    final controller = widget.controller;
    final week = controller.week;
    if (week == null) return null;
    final open = week.days.any((day) => !controller.isLocked(day));
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            key: const Key('schedule-send'),
            onPressed: !open || controller.sending ? null : _send,
            child: Text(!open ? 'Tuần này đã khóa' : (week.submittedAt == null ? 'Gửi lịch' : 'Gửi lại lịch')),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) => Scaffold(bottomNavigationBar: _sendBar(), body: _body(context)),
  );

  Widget _body(BuildContext context) => Builder(
    builder: (context) => ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final week = controller.week;
        final offlineAt = controller.offlineAt;
        final open = week != null && week.days.any((day) => !controller.isLocked(day));
        return Column(
          children: [
            const SubHeader(
              title: 'Lịch làm việc',
              subtitle: 'Ca sáng trước 12:00 · ca chiều từ 12:00. Đổi được tới 12:00 hôm trước',
            ),
            Expanded(
              child: week == null
                  ? (controller.error == null
                        ? const StateView.loading()
                        : StateView.error(
                            message: controller.error is ConnectionException
                                ? 'Chưa có mạng. Cần có mạng để xem lần đầu.'
                                : 'Không tải được lịch, thử lại sau',
                            onRetry: controller.load,
                          ))
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                      children: [
                        if (offlineAt != null) ...[
                          OfflineNotice(
                            key: const Key('info-offline'),
                            text: 'Chưa có mạng · số liệu lúc ${formatVnDateTime(offlineAt).split(' · ').last}',
                          ),
                          const SizedBox(height: 10),
                        ],
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: AppPalette.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFD5E3EE)),
                          ),
                          child: Row(
                            children: [
                              _weekTab(
                                'schedule-week-this',
                                'Tuần này',
                                controller.thisWeekStart,
                                week.weekStart == controller.thisWeekStart,
                              ),
                              _weekTab(
                                'schedule-week-next',
                                'Tuần sau',
                                controller.nextWeekStart,
                                week.weekStart == controller.nextWeekStart,
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  key: const Key('schedule-status'),
                                  week.submittedAt == null
                                      ? 'Chưa gửi'
                                      : 'Đã gửi lúc ${formatVnDateTime(week.submittedAt!)}',
                                  style: const TextStyle(fontSize: 13.5, color: AppPalette.muted),
                                ),
                              ),
                              Text(
                                week.submittedAt != null && week.shiftCount == 0
                                    ? 'Nghỉ cả tuần'
                                    : '${week.shiftCount} ca',
                                style: const TextStyle(fontSize: 13.5, color: AppPalette.muted),
                              ),
                            ],
                          ),
                        ),
                        if (open) ...[
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  key: const Key('schedule-all'),
                                  onPressed: () => controller.fillAll(true),
                                  child: const Text('Chọn cả tuần'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton(
                                  key: const Key('schedule-none'),
                                  onPressed: () => controller.fillAll(false),
                                  child: const Text('Nghỉ cả tuần'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                        for (final day in week.days) _day(day),
                      ],
                    ),
            ),
          ],
        );
      },
    ),
  );
}
