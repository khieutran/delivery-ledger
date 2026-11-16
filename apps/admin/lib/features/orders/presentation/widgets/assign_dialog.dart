import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../data/assignment_repository.dart';
import '../../data/order_models.dart';

/// Hỏi quản lý chia các đơn đang chọn cho ai. Trả kết quả khi đã chia, null khi đóng.
Future<AssignResult?> showAssignDialog(
  BuildContext context, {
  required AssignmentRepository repository,
  required List<OrderSummary> orders,
  DateTime? today,
}) {
  return showDialog<AssignResult>(
    context: context,
    builder: (_) => _AssignDialog(repository: repository, orders: orders, today: today ?? DateTime.now()),
  );
}

class _AssignDialog extends StatefulWidget {
  const _AssignDialog({required this.repository, required this.orders, required this.today});

  final AssignmentRepository repository;
  final List<OrderSummary> orders;
  final DateTime today;

  @override
  State<_AssignDialog> createState() => _AssignDialogState();
}

class _AssignDialogState extends State<_AssignDialog> {
  List<Assignee>? _people;
  String? _loadError;
  String? _saveError;
  String? _chosen;
  bool _saving = false;

  List<DateTime> get _dates {
    final days = {for (final order in widget.orders) DateUtils.dateOnly(order.ceremonyDate)}.toList()..sort();
    return days;
  }

  bool get _hasPastDay => _dates.any((day) => day.isBefore(DateUtils.dateOnly(widget.today)));

  /// Các ca của đơn đang chọn, ví dụ "16/11 Ca sáng" (specs/014 US3).
  List<String> get _shifts {
    final seen = <(DateTime, int), String>{};
    for (final order in widget.orders) {
      final day = DateUtils.dateOnly(order.ceremonyDate);
      final time = order.ceremonyTime;
      final shift = time == null ? 2 : (time.compareTo('12:00') < 0 ? 0 : 1);
      seen[(day, shift)] = '${day.day}/${day.month} ${const ['Ca sáng', 'Ca chiều', 'Cả ngày'][shift]}';
    }
    final keys = seen.keys.toList()..sort((a, b) => a.$1.compareTo(b.$1) != 0 ? a.$1.compareTo(b.$1) : a.$2 - b.$2);
    return [for (final key in keys) seen[key]!];
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final people = await widget.repository.assignees(_dates, orderIds: [for (final order in widget.orders) order.id]);
      // Người có lịch đứng đầu, giữ thứ tự tên trong từng nhóm.
      final sorted = [...people.where((person) => person.selectable), ...people.where((person) => !person.selectable)];
      if (mounted) setState(() => _people = sorted);
    } on Exception catch (error) {
      if (mounted) setState(() => _loadError = errorMessage(error));
    }
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final result = await widget.repository.assign([for (final order in widget.orders) order.id], _chosen!);
      if (mounted) Navigator.of(context).pop(result);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _saveError = error.message);
      // Lịch vừa đổi trên máy chủ: bỏ chọn và tải lại nhãn.
      if (error.code == 'SCHEDULE_CONFLICT') {
        setState(() => _chosen = null);
        await _load();
      }
    } on Exception catch (error) {
      if (mounted) setState(() => _saveError = errorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _body() {
    final people = _people;
    if (people == null) {
      return SizedBox(
        height: 160,
        child: LoadView(error: _loadError, onRetry: _load),
      );
    }
    if (people.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text('Chưa có nhân viên đang hoạt động. Thêm hoặc mở khóa nhân viên ở mục Nhân viên.'),
      );
    }
    final labelled = people.any((person) => person.schedule != null);
    return RadioGroup<String>(
      groupValue: _chosen,
      onChanged: (value) => setState(() => _chosen = value),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final person in people)
            Opacity(
              opacity: person.selectable ? 1 : 0.55,
              child: RadioListTile<String>(
                value: person.id,
                enabled: person.selectable,
                contentPadding: EdgeInsets.zero,
                title: Row(
                  children: [
                    Expanded(
                      child: Text(person.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    if (person.schedule case final schedule?) _ScheduleLabel(schedule.state),
                  ],
                ),
                subtitle: Text(
                  person.schedule?.reason ??
                      (person.orderCount == 0
                          ? 'Chưa có đơn trong ngày đã chọn'
                          : '${person.orderCount} đơn trong ngày đã chọn'),
                ),
              ),
            ),
          if (labelled)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Người không có lịch đúng ca không chọn được. Muốn chia, sửa lịch của họ ở mục Lịch làm việc trước.',
                style: TextStyle(fontSize: 12.5, color: AdminColors.muted),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Chia ${widget.orders.length} đơn cho', style: brandSerif(fontSize: 30, color: AdminColors.lamDeep)),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_hasPastDay)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Có đơn mang ngày đã qua. Kiểm tra lại trước khi chia.',
                    style: TextStyle(color: AdminColors.son, fontWeight: FontWeight.w600),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final shift in _shifts) Chip(label: Text(shift), visualDensity: VisualDensity.compact),
                  ],
                ),
              ),
              _body(),
              if (_saveError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_saveError!, style: const TextStyle(color: AdminColors.son)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), child: const Text('Đóng')),
        FilledButton(
          key: const Key('assign-confirm'),
          onPressed: _chosen == null || _saving ? null : _save,
          child: Text(_saving ? 'Đang chia…' : 'Chia đơn'),
        ),
      ],
    );
  }
}

/// Nhãn lịch: Có lịch (xanh), Thiếu lịch (đỏ), Chưa đăng ký tuần này (vàng).
class _ScheduleLabel extends StatelessWidget {
  const _ScheduleLabel(this.state);

  final ScheduleState state;

  @override
  Widget build(BuildContext context) {
    final (text, color, background) = switch (state) {
      ScheduleState.ok => ('Có lịch', const Color(0xFF2E7D32), const Color(0xFFE8F5E9)),
      ScheduleState.missing => ('Thiếu lịch', const Color(0xFFC62828), const Color(0xFFFDECEA)),
      ScheduleState.unregistered => ('Chưa đăng ký tuần này', const Color(0xFF9A5B00), const Color(0xFFFFF4E0)),
    };
    return Container(
      margin: const EdgeInsets.only(left: 8),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(6)),
      child: Text(
        text,
        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}
