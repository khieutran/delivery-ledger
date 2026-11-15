import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../../../shared/widgets/men_lam.dart';
import '../../data/catalog_repository.dart';
import '../widgets/package_dialog.dart';
import '../widgets/template_dialog.dart';

const _twoColumnWidth = 1100.0;

/// Bảng giá các gói và danh sách mẫu với hàng hóa mặc định.
class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, required this.repository});

  final CatalogRepository repository;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  List<CatalogPackage>? _packages;
  List<CatalogTemplate>? _templates;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final packages = await widget.repository.packagesList();
      final templates = await widget.repository.templatesList();
      if (mounted) {
        setState(() {
          _packages = packages;
          _templates = templates;
        });
      }
    } on Exception catch (error) {
      if (mounted) setState(() => _error = errorMessage(error));
    }
  }

  Future<void> _open(Widget dialog) async {
    final saved = await showDialog<bool>(context: context, builder: (_) => dialog);
    if (saved == true) await _load();
  }

  Widget _packagesPanel(List<CatalogPackage> packages) {
    return AdminPanel(
      title: 'Bảng giá',
      action: FilledButton.icon(
        key: const Key('add-package'),
        onPressed: () => _open(PackageDialog(repository: widget.repository)),
        icon: const Icon(Icons.add),
        label: const Text('Thêm gói'),
      ),
      child: Column(
        children: [
          for (final item in packages)
            _Row(
              icon: mamKindFor(templateName: '', packageName: item.name),
              title: item.name,
              detail: '${item.items.length} món chuẩn',
              trailing: Vnd.format(item.priceVnd),
              badge: item.isActive ? null : 'Ngừng dùng',
              editTooltip: 'Sửa ${item.name}',
              onEdit: () => _open(PackageDialog(repository: widget.repository, package: item)),
            ),
        ],
      ),
    );
  }

  Widget _templatesPanel(List<CatalogTemplate> templates) {
    return AdminPanel(
      title: 'Mẫu',
      action: FilledButton.icon(
        onPressed: () => _open(TemplateDialog(repository: widget.repository)),
        icon: const Icon(Icons.add),
        label: const Text('Thêm mẫu'),
      ),
      child: Column(
        children: [
          for (final item in templates)
            _Row(
              icon: mamKindFor(templateName: item.name, packageName: ''),
              title: item.name,
              trailing: '',
              detail: item.photos.isEmpty && item.steps.isEmpty
                  ? 'Chưa có ảnh hay hướng dẫn'
                  : '${item.photos.length} ảnh · ${item.steps.length} bước',
              badge: item.isActive ? null : 'Ngừng dùng',
              editTooltip: 'Sửa ${item.name}',
              onEdit: () => _open(TemplateDialog(repository: widget.repository, template: item)),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final packages = _packages;
    final templates = _templates;
    if (packages == null || templates == null) return LoadView(error: _error, onRetry: _load);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _twoColumnWidth;
        final panels = [_packagesPanel(packages), _templatesPanel(templates)];
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const PageHeader(title: 'Bảng giá và mẫu', subtitle: 'Đổi giá chỉ áp dụng cho đơn tạo sau'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: panels[0]),
                        const SizedBox(width: 20),
                        Expanded(child: panels[1]),
                      ],
                    )
                  : Column(children: [panels[0], const SizedBox(height: 20), panels[1]]),
            ),
          ],
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.trailing,
    required this.editTooltip,
    required this.onEdit,
    this.badge,
    this.detail,
  });

  final MamKind icon;
  final String title;

  /// Dòng phụ nhỏ dưới tên (ví dụ "3 món chuẩn").
  final String? detail;
  final String trailing;
  final String? badge;
  final String editTooltip;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final inactive = badge != null;
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AdminColors.line)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          MamIcon(kind: icon),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: inactive ? AdminColors.muted : AdminColors.ink,
                  ),
                ),
                if (detail != null) Text(detail!, style: const TextStyle(fontSize: 13, color: AdminColors.muted)),
                if (inactive)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      border: Border.all(color: AdminColors.line),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(badge!, style: const TextStyle(fontSize: 12, color: AdminColors.muted)),
                  ),
              ],
            ),
          ),
          Text(
            trailing,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AdminColors.ink),
          ),
          IconButton(tooltip: editTooltip, icon: const Icon(Icons.edit_outlined), onPressed: onEdit),
        ],
      ),
    );
  }
}
