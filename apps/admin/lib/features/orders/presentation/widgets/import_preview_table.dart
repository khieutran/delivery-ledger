import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../controllers/import_controller.dart';
import 'order_labels.dart';

const _errorColor = Color(0xFFB3261E);
const _warningColor = Color(0xFF8A4B00);

/// Bảng xem trước: mỗi dòng có ô chọn, thông tin chính, lỗi, cảnh báo và nút sửa.
class ImportPreviewTable extends StatelessWidget {
  const ImportPreviewTable({super.key, required this.rows, required this.onToggle, required this.onEdit});

  final List<ImportRow> rows;
  final ValueChanged<ImportRow> onToggle;
  final ValueChanged<ImportRow> onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (index, row) in rows.indexed) _Row(index: index, row: row, onToggle: onToggle, onEdit: onEdit),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.index, required this.row, required this.onToggle, required this.onEdit});

  final int index;
  final ImportRow row;
  final ValueChanged<ImportRow> onToggle;
  final ValueChanged<ImportRow> onEdit;

  @override
  Widget build(BuildContext context) {
    final check = row.check;
    final draft = check.draft;
    final when = draft.ceremonyDate == null
        ? 'Chưa có ngày'
        : '${formatDay(draft.ceremonyDate!)}${draft.ceremonyTime == null ? '' : ' ${draft.ceremonyTime}'}';
    final difference = check.priceDifferenceVnd;
    final price = draft.priceVnd == null ? '—' : Vnd.format(draft.priceVnd!);
    return Container(
      decoration: BoxDecoration(
        color: check.isValid ? null : const Color(0x0DB3261E),
        border: const Border(bottom: BorderSide(color: Color(0xFFE3ECF4))),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            key: Key('import-row-$index'),
            value: row.selected,
            onChanged: check.isValid ? (_) => onToggle(row) : null,
            semanticLabel: 'Chọn dòng ${check.rowNumber}',
          ),
          SizedBox(
            width: 44,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('${check.rowNumber}', style: const TextStyle(color: AppPalette.muted)),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 24,
                runSpacing: 4,
                children: [
                  _Field(
                    width: 180,
                    title: draft.customerName.isEmpty ? '—' : draft.customerName,
                    detail: draft.phones.join(' - '),
                  ),
                  _Field(width: 140, title: draft.district, detail: draft.address),
                  _Field(width: 200, title: draft.packageName ?? 'Chưa rõ gói', detail: draft.templateName),
                  _Field(width: 150, title: when, detail: draft.staffLabel),
                  _Field(
                    width: 170,
                    title: price,
                    detail: [
                      'Cọc ${Vnd.format(draft.depositVnd)}',
                      if (difference != null && difference != 0)
                        'Lệch ${difference > 0 ? '+' : '-'}${Vnd.format(difference.abs())}',
                    ].join(' · '),
                  ),
                  SizedBox(
                    width: 260,
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (row.isDuplicate) const _Tag(text: 'Trùng', color: _warningColor),
                        for (final error in check.errors) _Tag(text: error, color: _errorColor),
                        for (final warning in check.warnings) _Tag(text: warning, color: _warningColor),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sửa dòng ${check.rowNumber}',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => onEdit(row),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.width, required this.title, required this.detail});

  final double width;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppPalette.ink),
          ),
          if (detail.isNotEmpty) Text(detail, style: const TextStyle(fontSize: 13, color: AppPalette.muted)),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
