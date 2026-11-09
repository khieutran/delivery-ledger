import 'package:flutter/material.dart';

/// Kết quả nhân viên chọn sau khi gọi khách.
typedef ContactResult = ({String result, String note});

/// Hỏi đã gọi được hay chưa, kèm ghi chú. Trả null khi bấm Hủy.
Future<ContactResult?> showContactResultDialog(BuildContext context) =>
    showDialog<ContactResult>(context: context, builder: (_) => const _ContactResultDialog());

class _ContactResultDialog extends StatefulWidget {
  const _ContactResultDialog();

  @override
  State<_ContactResultDialog> createState() => _ContactResultDialogState();
}

class _ContactResultDialogState extends State<_ContactResultDialog> {
  // Ô ghi chú sống cùng hộp, nên không bị hủy khi hộp còn đang chạy hiệu ứng đóng.
  final _note = TextEditingController();
  String? _result;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Widget _choice(String value, String label) => ListTile(
    title: Text(label),
    minTileHeight: 48,
    trailing: _result == value ? const Icon(Icons.check_circle) : null,
    onTap: () => setState(() => _result = value),
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Kết quả liên hệ'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _choice('REACHED', 'Đã gọi được'),
          _choice('NOT_REACHED', 'Chưa gọi được'),
          TextField(
            controller: _note,
            maxLength: 500,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Ghi chú (không bắt buộc)'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(
          onPressed: _result == null
              ? null
              : () => Navigator.pop<ContactResult>(context, (result: _result!, note: _note.text.trim())),
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
