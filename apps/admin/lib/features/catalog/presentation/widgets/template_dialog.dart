import 'package:flutter/material.dart';

import '../../../../shared/widgets/admin_panel.dart';
import '../../../../shared/widgets/items_editor.dart';
import '../../data/catalog_repository.dart';

/// Thêm hoặc sửa một mẫu cùng hàng hóa mặc định. Trả về true khi đã lưu.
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
  late final _rows = [
    for (final item in widget.template?.items ?? const <CatalogItem>[]) ItemRow.fromJson(item.toJson()),
  ];
  late bool _active = widget.template?.isActive ?? true;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final items = _rows.map((row) => CatalogItem.fromJson(row.toJson())).toList();
    try {
      final existing = widget.template;
      if (existing == null) {
        await widget.repository.createTemplate(_name.text.trim(), items);
      } else {
        await widget.repository.updateTemplate(existing.id, name: _name.text.trim(), isActive: _active, items: items);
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
                const Text('Hàng hóa mặc định', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                ItemsEditor(
                  rows: _rows,
                  onAdd: () => setState(() => _rows.add(ItemRow())),
                  onRemove: (index) => setState(() => _rows.removeAt(index).dispose()),
                ),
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
