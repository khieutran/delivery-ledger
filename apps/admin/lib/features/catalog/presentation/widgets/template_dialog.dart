import 'package:flutter/material.dart';

import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/widgets/admin_panel.dart';
import '../../data/catalog_repository.dart';

/// Thêm hoặc sửa một mẫu bày trí. Hàng hóa nằm ở gói (specs/013 R1). Trả về true khi đã lưu.
class TemplateDialog extends StatefulWidget {
  const TemplateDialog({super.key, required this.repository, this.template});

  final CatalogRepository repository;
  final CatalogTemplate? template;

  @override
  State<TemplateDialog> createState() => _TemplateDialogState();
}

class _TemplateDialogState extends State<TemplateDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.template?.name);
  late bool _active = widget.template?.isActive ?? true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final existing = widget.template;
      if (existing == null) {
        await widget.repository.createTemplate(_name.text.trim());
      } else {
        await widget.repository.updateTemplate(existing.id, name: _name.text.trim(), isActive: _active);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on Exception catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = errorMessage(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.template != null;
    return AlertDialog(
      title: Text(editing ? 'Sửa mẫu' : 'Thêm mẫu'),
      content: SizedBox(
        width: 720,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const Key('template-name'),
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Tên mẫu'),
                  validator: (value) => (value ?? '').trim().isEmpty ? 'Nhập tên mẫu' : null,
                ),
                if (editing)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Đang dùng'),
                    value: _active,
                    onChanged: (value) => setState(() => _active = value),
                  ),
                const SizedBox(height: 12),
                Container(
                  key: const Key('template-items-moved'),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF6E2),
                    border: Border.all(color: const Color(0xFFF2D48F)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Danh sách hàng hóa của mẫu đã chuyển sang hàng chuẩn của gói',
                    style: TextStyle(color: Color(0xFF6B4B00)),
                  ),
                ),
                const SizedBox(height: 8),
                const Text('Mẫu chỉ còn ảnh và cách bày.', style: TextStyle(fontSize: 12.5, color: AppPalette.muted)),
                if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(false), child: const Text('Hủy')),
        FilledButton(key: const Key('template-save'), onPressed: _saving ? null : _save, child: const Text('Lưu')),
      ],
    );
  }
}
