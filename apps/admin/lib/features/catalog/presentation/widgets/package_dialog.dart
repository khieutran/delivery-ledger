import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/widgets/admin_panel.dart';
import '../../data/catalog_repository.dart';

/// Thêm hoặc sửa một gói. Trả về true khi đã lưu.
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
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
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
    try {
      final existing = widget.package;
      if (existing == null) {
        await widget.repository.createPackage(name, price);
      } else {
        await widget.repository.updatePackage(existing.id, name: name, priceVnd: price, isActive: _active);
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
        width: 400,
        child: Form(
          key: _form,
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
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
            ],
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
