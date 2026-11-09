import 'package:flutter/material.dart';

import '../../../../app/app_theme.dart';

const _minReason = 3;
const _maxReason = 500;

/// Hỏi lý do trả đơn về quản lý. Trả lý do đã bỏ khoảng trắng, null khi bấm Hủy.
/// [initialReason] điền sẵn lý do gợi ý (ví dụ từ cảnh báo Sát giờ), sửa được.
Future<String?> showRejectDialog(BuildContext context, {required String orderCode, String initialReason = ''}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _RejectDialog(orderCode: orderCode, initialReason: initialReason),
    );

class _RejectDialog extends StatefulWidget {
  const _RejectDialog({required this.orderCode, required this.initialReason});

  final String orderCode;
  final String initialReason;

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  late final _reason = TextEditingController(text: widget.initialReason);

  bool get _valid => _reason.text.trim().length >= _minReason;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: Text('Trả đơn ${widget.orderCode} về quản lý?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Quản lý sẽ chia đơn này cho người khác. Ghi rõ lý do để quản lý xếp lại cho hợp.'),
          const SizedBox(height: 12),
          TextField(
            key: const Key('reject-reason'),
            controller: _reason,
            autofocus: true,
            maxLength: _maxReason,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Lý do (bắt buộc)', hintText: 'Ví dụ: trùng giờ đơn chị Lan'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(
          key: const Key('reject-confirm'),
          style: FilledButton.styleFrom(backgroundColor: CourierColors.end),
          onPressed: _valid ? () => Navigator.pop(context, _reason.text.trim()) : null,
          child: const Text('Trả đơn'),
        ),
      ],
    );
  }
}
