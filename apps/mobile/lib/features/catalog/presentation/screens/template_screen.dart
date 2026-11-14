import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/widgets/gradient_header.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../data/catalog_models.dart';
import '../../data/catalog_repository.dart';

/// Giờ Việt Nam HH:mm, đổi tường minh sang +7 để không phụ thuộc múi giờ máy.
String _vnClock(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  return '${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')}';
}

/// Màn mẫu bày trí: ảnh lướt được, các bước đánh số (specs/013 US2, contracts/ui.md).
class TemplateScreen extends StatefulWidget {
  const TemplateScreen({super.key, required this.repository, required this.templateId, required this.title});

  final CatalogRepository repository;
  final String templateId;

  /// Tên mẫu hiện ngay lúc đang tải.
  final String title;

  @override
  State<TemplateScreen> createState() => _TemplateScreenState();
}

class _TemplateScreenState extends State<TemplateScreen> {
  Fetched<TemplateInfo>? _fetched;
  Object? _error;
  bool _loading = true;
  final _photos = <String, Future<Uint8List?>>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fetched = await widget.repository.template(widget.templateId);
      if (mounted) setState(() => _fetched = fetched);
    } on Exception catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Uint8List?> _photo(String id) => _photos.putIfAbsent(id, () => widget.repository.photo(id));

  @override
  Widget build(BuildContext context) {
    final info = _fetched?.data;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          GradientHeader(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  tooltip: 'Quay lại',
                  color: Colors.white,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          info?.name ?? widget.title,
                          style: brandSerif(fontSize: 28, color: Colors.white, height: 1.15),
                        ),
                        if (info != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Mẫu bày trí · ${info.photoIds.length} ảnh · ${info.steps.length} bước'
                            '${info.isActive ? '' : ' · ngừng dùng'}',
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_loading && info == null)
            const Padding(padding: EdgeInsets.only(top: 80), child: StateView.loading())
          else if (info == null)
            StateView.error(message: _errorText(_error), onRetry: _load)
          else
            ..._body(info),
        ],
      ),
    );
  }

  String _errorText(Object? error) {
    if (error is ConnectionException) return 'Chưa có mạng. Cần có mạng để xem lần đầu.';
    if (error is ApiException && error.statusCode == 404) return 'Không tìm thấy mẫu này';
    if (error is ApiException) return error.message;
    return 'Không tải được mẫu, thử lại sau';
  }

  List<Widget> _body(TemplateInfo info) {
    final offlineAt = _fetched?.offlineAt;
    return [
      if (offlineAt != null)
        _padded(
          Container(
            key: const Key('info-offline'),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(color: AppPalette.noticeSurface, borderRadius: BorderRadius.circular(12)),
            child: Text(
              'Chưa có mạng · số liệu lúc ${_vnClock(offlineAt)}',
              style: const TextStyle(color: AppPalette.noticeText),
            ),
          ),
        ),
      if (info.isEmpty)
        _padded(
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text(
              'Chưa có ảnh hay hướng dẫn cho mẫu này',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: AppPalette.muted),
            ),
          ),
        ),
      if (info.photoIds.isNotEmpty) _padded(_Gallery(photoIds: info.photoIds, load: _photo)),
      if (info.steps.isNotEmpty) _padded(_Steps(steps: info.steps)),
      _padded(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: AppPalette.noticeSurface, borderRadius: BorderRadius.circular(12)),
          child: const Text(
            'Mẫu chỉ hướng dẫn cách bày. Hàng cần mang theo xem ở khung Hàng hóa của đơn.',
            style: TextStyle(color: AppPalette.noticeText, fontSize: 14.5, height: 1.4),
          ),
        ),
      ),
    ];
  }

  Widget _padded(Widget child) => Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 0), child: child);
}

/// Ảnh lướt qua lại, số "1/3", hàng ảnh nhỏ; bấm ảnh mở toàn màn hình.
class _Gallery extends StatefulWidget {
  const _Gallery({required this.photoIds, required this.load});

  final List<String> photoIds;
  final Future<Uint8List?> Function(String id) load;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final _pages = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int index) =>
      _pages.animateToPage(index, duration: const Duration(milliseconds: 250), curve: Curves.easeOutCubic);

  Future<void> _openFull(String id) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        key: const Key('template-photo-full'),
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: Center(
                    child: _Photo(future: widget.load(id), fit: BoxFit.contain, dark: true),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  key: const Key('template-photo-close'),
                  tooltip: 'Đóng',
                  style: IconButton.styleFrom(backgroundColor: Colors.white24, minimumSize: const Size(48, 48)),
                  color: Colors.white,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final count = widget.photoIds.length;
    return Column(
      key: const Key('template-gallery'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: const Color(0xFF1B2735),
                    child: PageView.builder(
                      controller: _pages,
                      itemCount: count,
                      onPageChanged: (index) => setState(() => _index = index),
                      itemBuilder: (context, index) => Semantics(
                        button: true,
                        label: 'Ảnh ${index + 1} trên $count, bấm để phóng to',
                        child: GestureDetector(
                          key: Key('template-photo-$index'),
                          onTap: () => _openFull(widget.photoIds[index]),
                          child: _Photo(future: widget.load(widget.photoIds[index]), fit: BoxFit.cover, dark: true),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
                    child: Text('${_index + 1}/$count', style: const TextStyle(color: Colors.white, fontSize: 13)),
                  ),
                ),
                if (count > 1) ...[
                  Positioned(
                    left: 4,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _NavButton(
                        icon: Icons.chevron_left,
                        label: 'Ảnh trước',
                        onPressed: _index > 0 ? () => _go(_index - 1) : null,
                      ),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: _NavButton(
                        icon: Icons.chevron_right,
                        label: 'Ảnh sau',
                        onPressed: _index < count - 1 ? () => _go(_index + 1) : null,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (count > 1) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: count,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) => Semantics(
                button: true,
                selected: index == _index,
                label: 'Ảnh ${index + 1}',
                child: GestureDetector(
                  key: Key('template-thumb-$index'),
                  onTap: () => _go(index),
                  child: Container(
                    width: 64,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      border: Border.all(color: index == _index ? AppPalette.primary : Colors.transparent, width: 2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(7),
                      child: _Photo(future: widget.load(widget.photoIds[index]), fit: BoxFit.cover, compact: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 6),
        const Text('Bấm ảnh để phóng to', style: TextStyle(fontSize: 13, color: AppPalette.muted)),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: label,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: Colors.white.withValues(alpha: 0.85),
      disabledBackgroundColor: Colors.white.withValues(alpha: 0.35),
      foregroundColor: AppPalette.ink,
      minimumSize: const Size(44, 44),
    ),
    icon: Icon(icon),
  );
}

/// Một ảnh từ bản lưu hoặc máy chủ; không có thì ô "Ảnh chưa tải".
class _Photo extends StatelessWidget {
  const _Photo({required this.future, required this.fit, this.dark = false, this.compact = false});

  final Future<Uint8List?> future;
  final BoxFit fit;
  final bool dark;
  final bool compact;

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: future,
    builder: (context, snapshot) {
      final bytes = snapshot.data;
      if (bytes != null) {
        return Image.memory(
          bytes,
          fit: fit,
          width: double.infinity,
          height: double.infinity,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _missing(),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return Center(
          child: SizedBox.square(
            dimension: compact ? 14 : 24,
            child: CircularProgressIndicator(strokeWidth: 2, color: dark ? Colors.white70 : null),
          ),
        );
      }
      return _missing();
    },
  );

  Widget _missing() {
    final color = dark ? Colors.white70 : AppPalette.muted;
    if (compact) {
      return ColoredBox(
        color: AppPalette.paperEdge,
        child: Icon(Icons.image_not_supported_outlined, size: 18, color: color, semanticLabel: 'Ảnh chưa tải'),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.image_not_supported_outlined, color: color, size: 32),
          const SizedBox(height: 6),
          Text('Ảnh chưa tải', style: TextStyle(color: color, fontSize: 15)),
        ],
      ),
    );
  }
}

/// Khung "Cách bày": các bước đánh số tròn.
class _Steps extends StatelessWidget {
  const _Steps({required this.steps});

  final List<String> steps;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('template-steps'),
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
    decoration: BoxDecoration(color: AppPalette.surface, borderRadius: BorderRadius.circular(18)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Cách bày', style: brandSerif(fontSize: 22, color: AppPalette.ink)),
        const SizedBox(height: 4),
        for (final (index, step) in steps.indexed)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: index == 0 ? null : const Border(top: BorderSide(color: Color(0xFFD5E3EE))),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(color: AppPalette.skyBottom, shape: BoxShape.circle),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(step, style: const TextStyle(fontSize: 16, height: 1.45, color: AppPalette.ink)),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
