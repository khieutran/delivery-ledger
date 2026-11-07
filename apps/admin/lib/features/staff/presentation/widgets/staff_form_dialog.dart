import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/staff_repository.dart';

/// Form thêm hoặc sửa nhân viên. Đóng và trả kết quả của [onSave] khi lưu xong.
class StaffFormDialog<T> extends StatefulWidget {
  const StaffFormDialog({super.key, required this.title, required this.onSave, this.member});

  final String title;
  final Future<T> Function(String fullName, String phone) onSave;
  final StaffMember? member;

  @override
  State<StaffFormDialog<T>> createState() => _StaffFormDialogState<T>();
}

class _StaffFormDialogState<T> extends State<StaffFormDialog<T>> {
  late final _name = TextEditingController(text: widget.member?.fullName);
  late final _phone = TextEditingController(text: widget.member?.phone);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final result = await widget.onSave(_name.text, _phone.text);
      if (mounted) Navigator.of(context).pop(result);
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = error.message;
        });
      }
    } on ConnectionException {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Không kết nối được máy chủ, vui lòng thử lại';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('staff-name'),
            controller: _name,
            decoration: const InputDecoration(labelText: 'Họ tên'),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('staff-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Số điện thoại'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Hủy')),
        ElevatedButton(
          key: const Key('staff-save'),
          onPressed: _saving ? null : _save,
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
