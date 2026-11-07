import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Một dòng hàng hóa đang sửa.
class ItemRow {
  ItemRow({String name = '', String unit = '', int? quantity, String note = ''})
    : name = TextEditingController(text: name),
      unit = TextEditingController(text: unit),
      quantity = TextEditingController(text: quantity?.toString() ?? '1'),
      note = TextEditingController(text: note);

  /// Từ JSON `{name, unit, quantity, note}` của gói, mẫu hoặc đơn.
  factory ItemRow.fromJson(Map<String, dynamic> json) => ItemRow(
    name: json['name'] as String,
    unit: json['unit'] as String,
    quantity: json['quantity'] as int,
    note: json['note'] as String? ?? '',
  );

  final TextEditingController name;
  final TextEditingController unit;
  final TextEditingController quantity;
  final TextEditingController note;

  Map<String, dynamic> toJson() => {
    'name': name.text.trim(),
    'unit': unit.text.trim(),
    'quantity': int.parse(quantity.text.trim()),
    'note': note.text.trim(),
  };

  void dispose() {
    for (final controller in [name, unit, quantity, note]) {
      controller.dispose();
    }
  }
}

/// Bảng hàng hóa: tên, đơn vị tính, số lượng, ghi chú; thêm và xóa dòng.
/// Đặt trong một [Form] để kiểm tra từng ô.
class ItemsEditor extends StatelessWidget {
  const ItemsEditor({super.key, required this.rows, required this.onAdd, required this.onRemove});

  final List<ItemRow> rows;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  static String? _required(String? value) => (value ?? '').trim().isEmpty ? 'Bắt buộc' : null;

  static String? _quantity(String? value) {
    final number = int.tryParse((value ?? '').trim());
    return number == null || number < 1 ? 'Từ 1' : null;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, row) in rows.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 28,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text('${index + 1}', style: const TextStyle(color: AppPalette.muted)),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: TextFormField(
                    key: const Key('item-name'),
                    controller: row.name,
                    decoration: const InputDecoration(labelText: 'Tên hàng', isDense: true),
                    validator: _required,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    key: const Key('item-unit'),
                    controller: row.unit,
                    decoration: const InputDecoration(labelText: 'ĐVT', isDense: true),
                    validator: _required,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    key: const Key('item-quantity'),
                    controller: row.quantity,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'SL', isDense: true),
                    validator: _quantity,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    key: const Key('item-note'),
                    controller: row.note,
                    decoration: const InputDecoration(labelText: 'Ghi chú', isDense: true),
                  ),
                ),
                IconButton(
                  tooltip: 'Xóa dòng ${index + 1}',
                  icon: const Icon(Icons.close),
                  onPressed: () => onRemove(index),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('item-add'),
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Thêm hàng'),
          ),
        ),
      ],
    );
  }
}
