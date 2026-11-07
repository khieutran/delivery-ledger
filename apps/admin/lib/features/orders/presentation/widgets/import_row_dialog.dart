import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/order_input.dart';
import 'order_labels.dart';

/// Sửa một dòng đọc từ file. Trả về đơn đã sửa.
class ImportRowDialog extends StatefulWidget {
  const ImportRowDialog({super.key, required this.draft, required this.catalog, required this.rowNumber});

  final OrderDraft draft;
  final CatalogSnapshot catalog;
  final int rowNumber;

  @override
  State<ImportRowDialog> createState() => _ImportRowDialogState();
}

class _ImportRowDialogState extends State<ImportRowDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.draft.customerName);
  late final _phones = TextEditingController(text: widget.draft.phones.join(' - '));
  late final _address = TextEditingController(text: widget.draft.address);
  late final _time = TextEditingController(text: widget.draft.ceremonyTime ?? '');
  late final _price = TextEditingController(text: widget.draft.priceVnd?.toString() ?? '');
  late final _deposit = TextEditingController(text: widget.draft.depositVnd.toString());
  late String _district = widget.draft.district;
  late String _package = widget.draft.packageName ?? '';
  late String _template = widget.draft.templateName;
  late DateTime? _date = widget.draft.ceremonyDate;

  @override
  void dispose() {
    for (final controller in [_name, _phones, _address, _time, _price, _deposit]) {
      controller.dispose();
    }
    super.dispose();
  }

  List<String> _phoneList() =>
      RegExp(r'0\d{9}').allMatches(_phones.text.replaceAll(RegExp(r'[\s.]'), '')).map((m) => m.group(0)!).toList();

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final time = _time.text.trim();
    Navigator.of(context).pop(
      widget.draft.copyWith(
        customerName: _name.text.trim(),
        phones: _phoneList(),
        district: _district,
        address: _address.text.trim(),
        ceremonyDate: _date,
        ceremonyTime: time.isEmpty ? null : OrderTextParser.parseTime(time),
        clearTime: time.isEmpty,
        packageName: _package,
        templateName: _template,
        priceVnd: Vnd.parse(_price.text),
        depositVnd: Vnd.parse(_deposit.text) ?? 0,
      ),
    );
  }

  /// Danh sách chọn gồm tên trong danh mục và tên đang có trong file.
  List<DropdownMenuItem<String>> _options(Iterable<String> names, String current) {
    final all = {...names, if (current.isNotEmpty) current};
    return [
      for (final name in all)
        DropdownMenuItem(
          value: name,
          child: Text(name, overflow: TextOverflow.ellipsis),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final catalog = widget.catalog;
    return AlertDialog(
      title: Text('Sửa dòng ${widget.rowNumber}'),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _half(
                  TextFormField(
                    key: const Key('edit-name'),
                    controller: _name,
                    decoration: const InputDecoration(labelText: 'Tên khách'),
                    validator: (value) => (value ?? '').trim().isEmpty ? 'Nhập tên khách' : null,
                  ),
                ),
                _half(
                  TextFormField(
                    key: const Key('edit-phones'),
                    controller: _phones,
                    decoration: const InputDecoration(
                      labelText: 'Số điện thoại',
                      helperText: 'Nhiều số cách nhau bằng dấu -',
                    ),
                    validator: (_) => _phoneList().isEmpty ? 'Cần ít nhất một số 10 chữ số' : null,
                  ),
                ),
                _half(
                  DropdownButtonFormField<String>(
                    initialValue: _district,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Quận/huyện'),
                    items: [
                      for (final district in Districts.all) DropdownMenuItem(value: district, child: Text(district)),
                    ],
                    onChanged: (value) => setState(() => _district = value ?? _district),
                  ),
                ),
                _half(
                  TextFormField(
                    key: const Key('edit-address'),
                    controller: _address,
                    decoration: const InputDecoration(labelText: 'Địa chỉ'),
                    validator: (value) => (value ?? '').trim().isEmpty ? 'Nhập địa chỉ' : null,
                  ),
                ),
                _half(
                  OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.event_outlined),
                    label: Text(_date == null ? 'Chọn ngày cúng' : 'Ngày ${formatDay(_date!)}'),
                  ),
                ),
                _half(
                  TextFormField(
                    key: const Key('edit-time'),
                    controller: _time,
                    decoration: const InputDecoration(labelText: 'Giờ', hintText: '9h, 2h chiều, 14:30'),
                    validator: (value) {
                      final text = (value ?? '').trim();
                      return text.isEmpty || OrderTextParser.parseTime(text) != null ? null : 'Giờ không đọc được';
                    },
                  ),
                ),
                _half(
                  DropdownButtonFormField<String>(
                    initialValue: _package.isEmpty ? null : _package,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Gói'),
                    items: _options(catalog.activePackages.map((item) => item.name), _package),
                    onChanged: (value) {
                      final known = catalog.packageNamed(value);
                      setState(() => _package = value ?? '');
                      if (known != null && _price.text.trim().isEmpty) _price.text = known.priceVnd.toString();
                    },
                  ),
                ),
                _half(
                  DropdownButtonFormField<String>(
                    initialValue: _template.isEmpty ? null : _template,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Mẫu'),
                    items: _options(catalog.activeTemplates.map((item) => item.name), _template),
                    onChanged: (value) => setState(() => _template = value ?? ''),
                  ),
                ),
                _half(
                  TextFormField(
                    key: const Key('edit-price'),
                    controller: _price,
                    decoration: const InputDecoration(labelText: 'Giá', suffixText: 'đ'),
                    validator: (value) => Vnd.parse(value) == null ? 'Giá không hợp lệ' : null,
                  ),
                ),
                _half(
                  TextFormField(
                    key: const Key('edit-deposit'),
                    controller: _deposit,
                    decoration: const InputDecoration(labelText: 'Tiền cọc', suffixText: 'đ'),
                    validator: (value) {
                      final deposit = Vnd.parse(value);
                      if (deposit == null) return 'Tiền cọc không hợp lệ';
                      final price = Vnd.parse(_price.text);
                      return price != null && deposit > price ? 'Tiền cọc lớn hơn giá' : null;
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Hủy')),
        FilledButton(key: const Key('edit-save'), onPressed: _save, child: const Text('Lưu dòng')),
      ],
    );
  }

  Widget _half(Widget child) => SizedBox(width: 274, child: child);
}
