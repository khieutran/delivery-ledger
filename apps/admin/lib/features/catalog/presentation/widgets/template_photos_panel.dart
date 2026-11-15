import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../data/catalog_repository.dart';

/// Một file ảnh chọn từ máy tính.
typedef PickedPhoto = ({String name, Uint8List bytes});

/// Tối đa 6 ảnh mỗi mẫu, mỗi ảnh JPEG hoặc PNG tối đa 3 MB (specs/013 FR-006, R3).
const maxTemplatePhotos = 6;
const maxTemplatePhotoBytes = 3 * 1024 * 1024;

Future<PickedPhoto?> _pickFromComputerImpl() async {
  final file = await openFile(
    acceptedTypeGroups: const [
      XTypeGroup(label: 'Ảnh', extensions: ['jpg', 'jpeg', 'png'], mimeTypes: ['image/jpeg', 'image/png']),
    ],
  );
  if (file == null) return null;
  return (name: file.name, bytes: await file.readAsBytes());
}

/// Kiểu ảnh theo đuôi file; máy chủ còn kiểm chữ ký file.
String? _contentType(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  return null;
}

/// Khung "Ảnh mẫu (N/6)": thêm ảnh từ máy tính, xóa (hỏi lại), kéo để đổi thứ tự.
/// Mỗi thao tác gửi lên máy chủ ngay, không chờ nút Lưu của hộp thoại.
class TemplatePhotosPanel extends StatefulWidget {
  const TemplatePhotosPanel({
    super.key,
    required this.repository,
    required this.templateId,
    required this.photos,
    this.pickPhoto = pickFromComputer,
    this.onChanged,
  });

  /// Chọn một ảnh từ máy tính bằng hộp chọn file của trình duyệt.
  static const pickFromComputer = _pickFromComputerImpl;

  final CatalogRepository repository;
  final String templateId;
  final List<TemplatePhotoInfo> photos;
  final Future<PickedPhoto?> Function() pickPhoto;

  /// Gọi sau mỗi lần ảnh đổi trên máy chủ.
  final VoidCallback? onChanged;

  @override
  State<TemplatePhotosPanel> createState() => _TemplatePhotosPanelState();
}

class _TemplatePhotosPanelState extends State<TemplatePhotosPanel> {
  late final _photos = [...widget.photos];
  final _bytes = <String, Future<Uint8List>>{};
  bool _busy = false;
  String? _error;

  Future<Uint8List> _image(String id) => _bytes.putIfAbsent(id, () => widget.repository.photoBytes(id));

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      widget.onChanged?.call();
    } on Exception catch (error) {
      if (mounted) setState(() => _error = errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _add() async {
    final picked = await widget.pickPhoto();
    if (picked == null || !mounted) return;
    final type = _contentType(picked.name);
    if (type == null) return setState(() => _error = 'Chỉ nhận ảnh JPEG hoặc PNG');
    if (picked.bytes.length > maxTemplatePhotoBytes) {
      return setState(() => _error = 'Ảnh quá 3 MB, chọn ảnh nhỏ hơn');
    }
    await _run(() async {
      final photo = await widget.repository.uploadPhoto(widget.templateId, picked.bytes, type);
      _bytes[photo.id] = Future.value(picked.bytes);
      setState(() => _photos.add(photo));
    });
  }

  Future<void> _delete(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa ảnh này khỏi mẫu?'),
        content: const Text('Nhân viên sẽ không còn thấy ảnh này.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Hủy')),
          FilledButton(
            key: const Key('template-photo-delete-confirm'),
            style: FilledButton.styleFrom(backgroundColor: AdminColors.son),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Xóa ảnh'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final photo = _photos[index];
    await _run(() async {
      await widget.repository.deletePhoto(widget.templateId, photo.id);
      setState(() => _photos.remove(photo));
    });
  }

  Future<void> _reorder(int from, int to) async {
    final before = [..._photos];
    setState(() {
      final photo = _photos.removeAt(from);
      _photos.insert(to > from ? to - 1 : to, photo);
    });
    await _run(() async {
      try {
        await widget.repository.updateTemplate(widget.templateId, photoOrder: [for (final p in _photos) p.id]);
      } on Exception {
        setState(
          () => _photos
            ..clear()
            ..addAll(before),
        );
        rethrow;
      }
    });
  }

  Widget _thumb(int index, TemplatePhotoInfo photo) => Padding(
    key: ValueKey(photo.id),
    padding: const EdgeInsets.only(right: 10),
    child: SizedBox(
      key: Key('template-photo-$index'),
      width: 132,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 132,
              height: 99,
              color: AdminColors.menPaper,
              child: FutureBuilder<Uint8List>(
                future: _image(photo.id),
                builder: (context, snapshot) => snapshot.hasData
                    ? Image.memory(
                        snapshot.data!,
                        fit: BoxFit.cover,
                        width: 132,
                        height: 99,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) =>
                            const Center(child: Icon(Icons.broken_image_outlined, color: AdminColors.muted)),
                      )
                    : Center(
                        child: snapshot.hasError
                            ? const Icon(Icons.broken_image_outlined, color: AdminColors.muted)
                            : const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
              ),
            ),
          ),
          Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.drag_indicator,
                      key: Key('template-photo-drag-$index'),
                      size: 20,
                      color: AdminColors.muted,
                      semanticLabel: 'Kéo để đổi thứ tự ảnh ${index + 1}',
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '${index + 1}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AdminColors.muted),
                ),
              ),
              IconButton(
                key: Key('template-photo-delete-$index'),
                tooltip: 'Xóa ảnh ${index + 1}',
                icon: const Icon(Icons.delete_outline, size: 20),
                color: AdminColors.son,
                onPressed: _busy ? null : () => _delete(index),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final full = _photos.length >= maxTemplatePhotos;
    return Column(
      key: const Key('template-photos'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Ảnh mẫu (${_photos.length}/$maxTemplatePhotos)', style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('JPEG, PNG · tối đa 3 MB/ảnh', style: TextStyle(fontSize: 12.5, color: AppPalette.muted)),
            ),
            OutlinedButton.icon(
              key: const Key('template-photo-add'),
              onPressed: _busy || full ? null : _add,
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 18),
              label: const Text('Thêm ảnh'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_photos.isEmpty)
          const Text(
            'Chưa có ảnh. Thêm ảnh bàn đã bày để nhân viên làm theo.',
            style: TextStyle(color: AppPalette.muted),
          )
        else
          SizedBox(
            height: 156,
            child: ReorderableListView(
              scrollDirection: Axis.horizontal,
              buildDefaultDragHandles: false,
              onReorder: _reorder,
              children: [for (final (index, photo) in _photos.indexed) _thumb(index, photo)],
            ),
          ),
        if (_busy) const LinearProgressIndicator(minHeight: 2),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
      ],
    );
  }
}
