import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../../../shared/widgets/sub_header.dart';
import '../../data/catalog_models.dart';
import '../controllers/catalog_controller.dart';
import 'package_screen.dart';
import 'template_screen.dart';

/// "Gói và mẫu": hai tab con, ô tìm không phân biệt dấu và hoa thường (specs/013 US4).
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.controller});

  final CatalogController controller;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  bool _templates = false;
  final _thumbs = <String, Future<Uint8List?>>{};

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.load();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(String name) => foldVietnamese(name).contains(foldVietnamese(_search.text.trim()));

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));

  Widget _tab(String key, String label, bool selected, VoidCallback onTap) => Expanded(
    child: Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        key: Key(key),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFD9E2F8) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: AppPalette.ink,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _packageRow(PackageInfo pkg) => ListTile(
    key: Key('catalog-package-${pkg.id}'),
    minTileHeight: 64,
    leading: const _Icon(Icons.inventory_2_outlined),
    title: Text(pkg.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
    subtitle: Text('${pkg.items.length} món chuẩn'),
    trailing: Text(Vnd.format(pkg.priceVnd), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
    onTap: () => _open(PackageScreen(name: pkg.name, priceVnd: pkg.priceVnd, items: pkg.items)),
  );

  Widget _templateRow(TemplateSummary template) {
    final repository = widget.controller.repository;
    final thumb = template.photoIds.isEmpty
        ? null
        : _thumbs.putIfAbsent(template.photoIds.first, () => repository.photo(template.photoIds.first));
    return ListTile(
      key: Key('catalog-template-${template.id}'),
      minTileHeight: 64,
      leading: thumb == null
          ? const _Icon(Icons.table_restaurant_outlined)
          : ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox.square(
                dimension: 42,
                child: FutureBuilder<Uint8List?>(
                  future: thumb,
                  builder: (context, snapshot) => snapshot.data == null
                      ? const _Icon(Icons.image_outlined)
                      : Image.memory(
                          snapshot.data!,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) => const _Icon(Icons.image_outlined),
                        ),
                ),
              ),
            ),
      title: Text(template.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      subtitle: Text(
        template.photoIds.isEmpty && template.steps.isEmpty
            ? 'Chưa có ảnh hay hướng dẫn'
            : '${template.photoIds.length} ảnh · ${template.steps.length} bước',
      ),
      trailing: const Icon(Icons.chevron_right, color: AppPalette.muted),
      onTap: () => _open(TemplateScreen(repository: repository, templateId: template.id, title: template.name)),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final info = controller.info;
        final offlineAt = controller.offlineAt;
        final packages = [
          for (final pkg in info?.packages ?? const <PackageInfo>[])
            if (_matches(pkg.name)) pkg,
        ];
        final templates = [
          for (final template in info?.templates ?? const <TemplateSummary>[])
            if (_matches(template.name)) template,
        ];
        final rows = _templates
            ? [for (final template in templates) _templateRow(template)]
            : [for (final pkg in packages) _packageRow(pkg)];
        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const SubHeader(title: 'Gói và mẫu'),
            if (info == null && controller.error == null)
              const Padding(padding: EdgeInsets.only(top: 80), child: StateView.loading())
            else if (info == null)
              StateView.error(
                message: controller.error is ConnectionException
                    ? 'Chưa có mạng. Cần có mạng để xem lần đầu.'
                    : 'Không tải được danh mục, thử lại sau',
                onRetry: controller.load,
              )
            else ...[
              if (offlineAt != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: OfflineNotice(
                    key: const Key('info-offline'),
                    text: 'Chưa có mạng · số liệu lúc ${formatVnDateTime(offlineAt).split(' · ').last}',
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppPalette.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFD5E3EE)),
                  ),
                  child: Row(
                    children: [
                      _tab(
                        'catalog-packages',
                        'Gói (${info.packages.length})',
                        !_templates,
                        () => setState(() => _templates = false),
                      ),
                      _tab(
                        'catalog-templates',
                        'Mẫu bày trí (${info.templates.length})',
                        _templates,
                        () => setState(() => _templates = true),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: TextField(
                  key: const Key('catalog-search'),
                  controller: _search,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Tìm theo tên (gõ không dấu cũng được)',
                    filled: true,
                    fillColor: AppPalette.surface,
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(tooltip: 'Xóa ô tìm', icon: const Icon(Icons.close), onPressed: _search.clear),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: rows.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          _templates ? 'Không có mẫu nào khớp' : 'Không có gói nào khớp',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, color: AppPalette.muted),
                        ),
                      )
                    : Material(
                        color: AppPalette.surface,
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            for (final (index, row) in rows.indexed) ...[if (index > 0) const Divider(height: 1), row],
                          ],
                        ),
                      ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _Icon extends StatelessWidget {
  const _Icon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(color: const Color(0xFFD9E2F8), borderRadius: BorderRadius.circular(12)),
    child: Icon(icon, color: AppPalette.skyBottom),
  );
}
