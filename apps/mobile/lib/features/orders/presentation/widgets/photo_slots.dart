import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import 'info_row.dart';

/// Ba ô ảnh Trước, Giữa, Sau. Hiện chỉ đánh dấu, chụp thật làm ở Phase 5.
class PhotoSlots extends StatefulWidget {
  const PhotoSlots({super.key, required this.enabled});

  final bool enabled;

  @override
  State<PhotoSlots> createState() => _PhotoSlotsState();
}

class _PhotoSlotsState extends State<PhotoSlots> {
  static const _labels = ['Trước', 'Giữa', 'Sau'];

  final _marked = <String>{};

  void _toggle(String label) {
    setState(() => _marked.contains(label) ? _marked.remove(label) : _marked.add(label));
  }

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Hình ảnh',
      child: Row(
        children: [
          for (final (index, label) in _labels.indexed) ...[
            if (index > 0) const SizedBox(width: 10),
            Expanded(
              child: _Slot(
                label: label,
                marked: _marked.contains(label),
                onTap: widget.enabled ? () => _toggle(label) : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({required this.label, required this.marked, required this.onTap});

  final String label;
  final bool marked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = marked ? CourierColors.money : AppPalette.muted;
    return Semantics(
      button: onTap != null,
      label: 'Ảnh $label',
      selected: marked,
      excludeSemantics: true,
      child: Material(
        color: CourierColors.background,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: AspectRatio(
            aspectRatio: 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(marked ? Icons.check_circle : Icons.photo_camera_outlined, color: color, size: 28),
                const SizedBox(height: 4),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
