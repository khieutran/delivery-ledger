import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../data/reconciliation_models.dart';
import 'recon_format.dart';

/// Hộp thoại tạo phiếu: xác nhận đã đối chiếu chuyển khoản, tiền mặt thực nhận (điền sẵn phải nộp), ghi chú khi lệch.
class CreateTicketDialog extends StatefulWidget {
  const CreateTicketDialog({super.key, required this.preview, required this.onSave});

  final ReconPreview preview;
  final Future<ReconTicket> Function(int receivedVnd, String note) onSave;

  @override
  State<CreateTicketDialog> createState() => _CreateTicketDialogState();
}

class _CreateTicketDialogState extends State<CreateTicketDialog> {
  late final _received = TextEditingController(text: plainMoney(widget.preview.dueVnd));
  final _note = TextEditingController();
  bool _checked = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _received.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final received = parseMoney(_received.text);
    final note = _note.text.trim();
    String? error;
    if (!_checked) {
      error = 'Cần xác nhận đã đối chiếu chuyển khoản với sao kê';
    } else if (received == null) {
      error = 'Tiền mặt thực nhận phải là số tiền nguyên';
    } else if (received != widget.preview.dueVnd && note.isEmpty) {
      error = 'Tiền thực nhận khác tiền phải nộp, cần ghi lý do';
    }
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final ticket = await widget.onSave(received!, note);
      if (mounted) Navigator.of(context).pop(ticket);
    } catch (failure) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = errorMessage(failure);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.preview;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: AdminColors.muted)),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
    return AlertDialog(
      title: const Text('Tạo phiếu đối soát'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              row('Số đơn', '${preview.orderCount}'),
              row('Tiền mặt đã nhận', Vnd.format(preview.cashVnd)),
              row('Chuyển khoản', '${preview.transferCount} đơn · ${Vnd.format(preview.transferVnd)}'),
              row('Tiền công', Vnd.format(preview.wageVnd)),
              row(dueLabel(preview.dueVnd), Vnd.format(preview.dueVnd.abs())),
              const SizedBox(height: 10),
              CheckboxListTile(
                key: const Key('recon-transfers-checked'),
                value: _checked,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (value) => setState(() => _checked = value ?? false),
                title: const Text('Đã đối chiếu các khoản chuyển khoản với sao kê ngân hàng'),
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('recon-received'),
                controller: _received,
                keyboardType: const TextInputType.numberWithOptions(signed: true),
                decoration: const InputDecoration(
                  labelText: 'Tiền mặt thực nhận (đ)',
                  helperText: 'Số âm là tiền công ty trả nhân viên',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('recon-note'),
                controller: _note,
                maxLength: 200,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú',
                  helperText: 'Bắt buộc khi số thực nhận khác số phải nộp',
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(_error!, style: const TextStyle(color: AdminColors.son)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(), child: const Text('Hủy')),
        FilledButton(
          key: const Key('recon-save'),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Đang lưu…' : 'Tạo phiếu'),
        ),
      ],
    );
  }
}
