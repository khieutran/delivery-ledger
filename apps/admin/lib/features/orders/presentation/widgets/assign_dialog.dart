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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final people = await widget.repository.assignees(_dates);
      if (mounted) setState(() => _people = people);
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
    return RadioGroup<String>(
      groupValue: _chosen,
      onChanged: (value) => setState(() => _chosen = value),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final person in people)
            RadioListTile<String>(
              value: person.id,
              contentPadding: EdgeInsets.zero,
              title: Text(person.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(
                person.orderCount == 0
                    ? 'Chưa có đơn trong ngày đã chọn'
                    : '${person.orderCount} đơn trong ngày đã chọn',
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
