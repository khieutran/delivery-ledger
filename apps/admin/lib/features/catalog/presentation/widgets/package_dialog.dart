import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/widgets/admin_panel.dart';
import '../../../../shared/widgets/items_editor.dart';
import '../../data/catalog_repository.dart';

/// Số món hàng chuẩn tối đa của một gói (specs/013 FR-001).
const maxPackageItems = 40;

/// Thêm hoặc sửa một gói cùng hàng chuẩn. Trả về true khi đã lưu.
class PackageDialog extends StatefulWidget {
  const PackageDialog({super.key, required this.repository, this.package});

  final CatalogRepository repository;
  final CatalogPackage? package;

  @override
  State<PackageDialog> createState() => _PackageDialogState();
}

class _PackageDialogState extends State<PackageDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.package?.name);
  late final _price = TextEditingController(
    text: widget.package == null ? '' : Vnd.format(widget.package!.priceVnd).replaceAll('đ', ''),
  );
  late bool _active = widget.package?.isActive ?? true;
  late final _rows = [
    for (final item in widget.package?.items ?? const <CatalogItem>[]) ItemRow.fromJson(item.toJson()),
  ];
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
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
    final name = _name.text.trim();
    final price = Vnd.parse(_price.text)!;
    final items = _rows.map((row) => CatalogItem.fromJson(row.toJson())).toList();
    try {
      final existing = widget.package;
      if (existing == null) {
        await widget.repository.createPackage(name, price, items: items);
      } else {
        await widget.repository.updatePackage(
          existing.id,
          name: name,
          priceVnd: price,
          isActive: _active,
          items: items,
        );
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
    final editing = widget.package != null;
    return AlertDialog(
      title: Text(editing ? 'Sửa gói' : 'Thêm gói'),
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
                  key: const Key('package-name'),
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Tên gói'),
                  validator: (value) => (value ?? '').trim().isEmpty ? 'Nhập tên gói' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('package-price'),
                  controller: _price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Giá', suffixText: 'đ'),
                  validator: (value) => Vnd.parse(value) == null ? 'Giá không hợp lệ' : null,
                ),
                if (editing)
                  SwitchListTile(
                    key: const Key('package-active'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Đang dùng'),
                    subtitle: const Text('Gói ngừng dùng không hiện khi tạo đơn mới'),
                    value: _active,
                    onChanged: (value) => setState(() => _active = value),
                  ),
                const SizedBox(height: 12),
                Text(
                  'Hàng chuẩn (${_rows.length}/$maxPackageItems)',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const Text(
                  'Đơn mới điền sẵn từ đây. Sửa hàng chuẩn không làm đổi đơn đã tạo.',
                  style: TextStyle(fontSize: 12.5, color: AppPalette.muted),
                ),
                const SizedBox(height: 8),
                ItemsEditor(
                  rows: _rows,
                  maxRows: maxPackageItems,
                  onAdd: () => setState(() => _rows.add(ItemRow())),
                  onRemove: (index) => setState(() => _rows.removeAt(index).dispose()),
                  onReorder: (from, to) => setState(() {
                    final row = _rows.removeAt(from);
                    _rows.insert(to > from ? to - 1 : to, row);
                  }),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _saving ? null : () => Navigator.of(context).pop(false), child: const Text('Hủy')),
        FilledButton(key: const Key('package-save'), onPressed: _saving ? null : _save, child: const Text('Lưu')),
      ],
    );
  }
}
