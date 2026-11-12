import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../assigned_orders/data/courier_order.dart';
import '../../../assigned_orders/data/photo_taker.dart';
import '../../data/completion_draft.dart';
import '../controllers/completion_controller.dart';
import 'payment_screen.dart';

/// Ảnh báo cáo bày trí: ba ô bắt buộc (trước, sau, toàn cảnh) và hai ô thêm (specs/011 US1).
class ReportPhotosScreen extends StatelessWidget {
  const ReportPhotosScreen({super.key, required this.controller, required this.order});

  final CompletionController controller;
  final CourierOrder order;

  Future<void> _take(BuildContext context, PhotoSlot slot) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.takePhoto(order.id, slot);
    } on CameraUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Ảnh báo cáo · ${order.code}')),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final draft = controller.draftOf(order.id);
          final missing = draft.missing;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const Text(
                'Chụp ảnh trước khi bày trí, rồi ảnh sau khi bày trí và ảnh toàn cảnh. Ảnh lưu trên máy, '
                'mất mạng vẫn chụp được.',
                style: TextStyle(color: AppPalette.muted, fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - 12) / 2;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final slot in reportSlots)
                        SizedBox(
                          width: width,
                          child: PhotoSlotTile(
                            slot: slot,
                            photo: draft.photos[slot],
                            required: requiredSlots.contains(slot),
                            onTap: () => _take(context, slot),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              if (missing.isNotEmpty)
                Text(
                  'Còn thiếu: ${missing.map(slotLabel).join(', ')}',
                  key: const Key('photos-missing'),
                  style: const TextStyle(color: AppPalette.errorText, fontSize: 15, fontWeight: FontWeight.w600),
                ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('photos-next'),
                onPressed: missing.isEmpty
                    ? () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => PaymentScreen(controller: controller, order: order)),
                      )
                    : null,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: const Text('Tiếp: Thanh toán'),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Một ô ảnh: chưa chụp thì icon máy ảnh, đã chụp thì ảnh thu nhỏ; chạm để chụp (lại).
class PhotoSlotTile extends StatelessWidget {
  const PhotoSlotTile({super.key, required this.slot, required this.photo, required this.onTap, this.required = false});

  final PhotoSlot slot;
  final DraftPhoto? photo;
  final bool required;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final taken = photo;
    return Semantics(
      button: true,
      label: taken == null ? 'Chụp ${slotLabel(slot)}' : 'Chụp lại ${slotLabel(slot)}',
      child: InkWell(
        key: Key('photo-slot-${slot.name}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            color: AppPalette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: taken == null && required ? AppPalette.primary : AppPalette.border, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 4 / 3,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
                  child: taken == null
                      ? const ColoredBox(
                          color: Color(0xFFEFF4FA),
                          child: Icon(Icons.photo_camera_outlined, size: 36, color: AppPalette.primary),
                        )
                      : Image.memory(taken.bytes, fit: BoxFit.cover, gaplessPlayback: true),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Text(
                  slot == PhotoSlot.extra1 || slot == PhotoSlot.extra2 ? '${slotLabel(slot)} (không bắt buộc)' : slotLabel(slot),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppPalette.ink, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
