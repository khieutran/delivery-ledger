import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/widgets/admin_panel.dart';
import '../../../../shared/widgets/men_lam.dart';
import '../../../catalog/data/catalog_repository.dart';
import '../../data/orders_repository.dart';
import '../controllers/import_controller.dart';
import '../widgets/import_preview_table.dart';
import '../widgets/import_row_dialog.dart';

Future<PickedFile?> pickExcelFile() async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(label: 'Excel', extensions: ['xlsx']),
    ],
  );
  if (file == null) return null;
  return (name: file.name, bytes: await file.readAsBytes());
}

/// Nhập đơn từ file Excel theo mẫu đơn cũ. Trả về true khi đã lưu.
class ImportPage extends StatefulWidget {
  const ImportPage({super.key, required this.orders, required this.catalog, this.pickFile = pickExcelFile, this.today});

  final OrdersRepository orders;
  final CatalogRepository catalog;
  final Future<PickedFile?> Function() pickFile;

  /// Chỉ truyền trong test để cố định ngày hôm nay.
  final DateTime? today;

  @override
  State<ImportPage> createState() => _ImportPageState();
}

class _ImportPageState extends State<ImportPage> {
  late final _controller = ImportController(orders: widget.orders, catalog: widget.catalog, today: widget.today);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final file = await widget.pickFile();
    if (file != null) await _controller.open(file);
  }

  Future<void> _edit(ImportRow row) async {
    final draft = await showDialog<OrderDraft>(
      context: context,
      builder: (_) =>
          ImportRowDialog(draft: row.check.draft, catalog: _controller.snapshot!, rowNumber: row.check.rowNumber),
    );
    if (draft != null) await _controller.update(row, draft);
  }

  Future<void> _save() async {
    final saved = await _controller.save();
    if (saved != null && mounted) Navigator.of(context).pop(true);
  }

  Widget _empty() {
    return AdminPanel(
      title: 'Chọn file',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'File .xlsx theo mẫu đơn cũ: STT, Nhân viên, Khách hàng, Khu vực, Mẫu cúng, Ngày đặt, Ngày cúng, Giờ, '
            'Địa chỉ, SĐT, Ghi chú, Giá. Tối đa 500 dòng.',
            style: TextStyle(fontSize: 15, height: 1.4, color: AppPalette.muted),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('import-pick'),
            onPressed: _controller.busy ? null : _pick,
            icon: const Icon(Icons.upload_file_outlined),
            label: const Text('Chọn file Excel'),
          ),
        ],
      ),
    );
  }

  Widget _preview() {
    final controller = _controller;
    return AdminPanel(
      title: controller.fileName,
      action: OutlinedButton.icon(
        key: const Key('import-pick'),
        onPressed: controller.busy ? null : _pick,
        icon: const Icon(Icons.swap_horiz),
        label: const Text('Chọn file khác'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${controller.rows.length} dòng · ${controller.selectedCount} sẽ lưu · '
            '${controller.errorCount} lỗi · ${controller.duplicateCount} trùng',
            style: const TextStyle(fontSize: 15, color: AppPalette.muted),
          ),
          const SizedBox(height: 8),
          ImportPreviewTable(rows: controller.rows, onToggle: controller.toggle, onEdit: _edit),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nhập đơn từ Excel')),
      body: MenLamBackground(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final controller = _controller;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (controller.busy) const LinearProgressIndicator(minHeight: 2),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      if (controller.error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            controller.error!,
                            style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 15),
                          ),
                        ),
                      if (controller.rows.isEmpty) _empty() else _preview(),
                    ],
                  ),
                ),
                if (controller.selectedCount > 0)
                  Material(
                    color: AppPalette.surface,
                    elevation: 8,
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.icon(
                            key: const Key('import-save'),
                            onPressed: controller.busy ? null : _save,
                            icon: const Icon(Icons.save_outlined),
                            label: Text('Lưu ${controller.selectedCount} đơn'),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
