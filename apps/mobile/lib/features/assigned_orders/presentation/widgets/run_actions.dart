import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../data/courier_order.dart';
import '../../data/photo_taker.dart';
import '../../data/run_repository.dart';
import '../../data/track_meter.dart';
import '../controllers/run_controller.dart';
import 'arrive_sheet.dart';
import 'location_consent_dialog.dart';

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

/// Giờ Việt Nam HH:mm, không theo múi giờ của máy.
String _vnTime(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  return '${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')}';
}

/// Nút chạy đơn trên thẻ của mục Đơn lên tuyến: Xuất phát, Tới nơi, Hủy xuất phát, Đã tới.
class RunActions extends StatelessWidget {
  const RunActions({
    super.key,
    required this.order,
    required this.controller,
    required this.primary,
    required this.onDirections,
  });

  final CourierOrder order;
  final RunController controller;

  /// Đơn đầu tiên chưa tới theo thứ tự tuyến: nút Xuất phát nổi bật.
  final bool primary;

  /// Mở Chỉ đường tới đơn này.
  final Future<void> Function(CourierOrder order) onDirections;

  @override
  Widget build(BuildContext context) {
    final status = controller.statusOf(order.id, order.status);
    final local = controller.localRun(order.id);
    final unsynced = controller.isUnsynced(order.id);
    final children = <Widget>[
      if (status == 'ON_THE_WAY' && local != null) ...[
        _Label('Đang tới · xuất phát ${_vnTime(local.startedAt)}'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              key: Key('run-arrive-${order.id}'),
              onPressed: () => _flows.arrive(context),
              style: FilledButton.styleFrom(
                backgroundColor: AppPalette.surface,
                foregroundColor: AppPalette.primary,
                minimumSize: const Size(44, 48),
              ),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Tới nơi'),
            ),
            TextButton(
              key: Key('run-cancel-${order.id}'),
              onPressed: () => _flows.cancel(context, order),
              style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(44, 48)),
              child: const Text('Hủy xuất phát'),
            ),
          ],
        ),
      ] else if (status == 'ARRIVED') ...[
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _Label(_arrivedText(local)),
            if (controller.canEditKm(order.id))
              TextButton.icon(
                key: Key('run-edit-km-${order.id}'),
                onPressed: () => _flows.editKm(context, order, local!),
                style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(44, 44)),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Sửa km'),
              ),
            if (local?.photoBase64 != null)
              TextButton.icon(
                key: Key('run-photo-${order.id}'),
                onPressed: () => _flows.showPhoto(context, local!.photoBase64!),
                style: TextButton.styleFrom(foregroundColor: Colors.white, minimumSize: const Size(44, 44)),
                icon: const Icon(Icons.image_outlined),
                label: const Text('Xem ảnh'),
              ),
          ],
        ),
      ] else if (status == 'CONTACTED')
        primary
            ? FilledButton.icon(
                key: Key('run-start-${order.id}'),
                onPressed: () => _flows.start(context, order),
                style: FilledButton.styleFrom(
                  backgroundColor: CourierColors.start,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(44, 48),
                ),
                icon: const Icon(Icons.two_wheeler),
                label: const Text('Xuất phát'),
              )
            : OutlinedButton.icon(
                key: Key('run-start-${order.id}'),
                onPressed: () => _flows.start(context, order),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white),
                  minimumSize: const Size(44, 48),
                ),
                icon: const Icon(Icons.two_wheeler),
                label: const Text('Xuất phát'),
              ),
      if (unsynced)
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined, size: 18, color: Colors.white),
              SizedBox(width: 6),
              Text('Chưa đồng bộ', style: TextStyle(color: Colors.white, fontSize: 15)),
            ],
          ),
        ),
    ];
    if (children.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: children);
  }

  String _arrivedText(LocalRun? local) {
    final arrivedAt = local?.arrivedAt ?? order.run?.arrivedAt;
    final meters = local?.meters ?? order.run?.meters;
    if (arrivedAt == null) return 'Đã tới';
    return 'Đã tới ${_vnTime(arrivedAt)} · ${formatKm(meters)}';
  }

  RunFlows get _flows => RunFlows(controller: controller, onDirections: onDirections);
}

/// Các luồng chạy đơn dùng chung cho thẻ giao, chi tiết đơn và nút cũ.
class RunFlows {
  const RunFlows({required this.controller, required this.onDirections});

  final RunController controller;

  /// Mở Chỉ đường tới một đơn.
  final Future<void> Function(CourierOrder order) onDirections;

  /// Xuất phát: chặn khi đang chạy đơn khác, giải thích quyền vị trí lần đầu, rồi hỏi mở Chỉ đường.
  Future<void> start(BuildContext context, CourierOrder order) async {
    final running = controller.active;
    if (running != null) {
      _say(context, 'Đang chạy đơn ${running.orderCode}. Tới nơi hoặc Hủy xuất phát đơn đó trước.');
      return;
    }
    if (!controller.consentShown) {
      if (!await showLocationConsent(context)) return;
      await controller.markConsentShown();
    }
    final outcome = await controller.start(order);
    if (!context.mounted || outcome != StartOutcome.started) return;
    final open = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Mở Chỉ đường tới ${order.code}?'),
        actions: [
          TextButton(
            key: const Key('run-skip-maps'),
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Không'),
          ),
          FilledButton(
            key: const Key('run-open-maps'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Mở Chỉ đường'),
          ),
        ],
      ),
    );
    if (open == true) await onDirections(order);
  }

  /// Tới nơi: chụp ảnh, xác nhận km, lưu.
  Future<void> arrive(BuildContext context) async {
    final ArriveDraft? draft;
    try {
      draft = await controller.takeArrivalPhoto();
    } on CameraUnavailable {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Chưa mở được máy ảnh'),
          content: const Text(
            'Cần chụp một ảnh tại nơi giao để Tới nơi. Hãy cho phép máy ảnh: '
            'Cài đặt > Ứng dụng > Sổ Giao Hàng > Quyền > Máy ảnh, rồi bấm Tới nơi lại.',
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đã hiểu'))],
        ),
      );
      return;
    }
    if (!context.mounted) return;
    if (draft == null) {
      _say(context, 'Chưa chụp ảnh nên chưa Tới nơi.');
      return;
    }
    final result = await showArriveSheet(context, draft);
    await controller.confirmArrive(draft, editedMeters: result.editedMeters);
  }

  /// Hủy xuất phát sau khi hỏi lại.
  Future<void> cancel(BuildContext context, CourierOrder order) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hủy xuất phát đơn ${order.code}?'),
        content: const Text('Đơn về lại Đã liên hệ, quãng đường vừa ghi bị bỏ.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Không')),
          FilledButton(
            key: const Key('run-cancel-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hủy xuất phát'),
          ),
        ],
      ),
    );
    if (ok == true) await controller.cancelRun();
  }

  Future<void> editKm(BuildContext context, CourierOrder order, LocalRun run) async {
    final meters = await showDialog<int>(context: context, builder: (_) => _EditKmDialog(run: run));
    if (meters != null) await controller.editKm(order.id, meters);
  }

  Future<void> showPhoto(BuildContext context, String base64) => showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.memory(base64Decode(base64), key: const Key('arrival-photo'), fit: BoxFit.contain),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
        ],
      ),
    ),
  );
}

/// Hộp sửa km của đơn đã tới; tách riêng để ô nhập không bị hủy khi hộp đang đóng.
class _EditKmDialog extends StatefulWidget {
  const _EditKmDialog({required this.run});

  final LocalRun run;

  @override
  State<_EditKmDialog> createState() => _EditKmDialogState();
}

class _EditKmDialogState extends State<_EditKmDialog> {
  final _form = GlobalKey<FormState>();
  late final _km = TextEditingController(text: formatKm(widget.run.meters).replaceAll(' km', ''));

  @override
  void dispose() {
    _km.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gps = widget.run.gpsMeters;
    return AlertDialog(
      scrollable: true,
      title: Text('Sửa km đơn ${widget.run.orderCode}'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(gps == null ? 'Không có GPS' : 'Km GPS: ${formatKm(gps)}'),
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('edit-km-field'),
              controller: _km,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Số km của chặng', suffixText: 'km'),
              validator: (value) => parseKm(value ?? '') == null ? 'Nhập số km từ 0 tới 500' : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(
          key: const Key('edit-km-save'),
          onPressed: () {
            if (_form.currentState!.validate()) Navigator.pop(context, parseKm(_km.text));
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
  );
}

/// Hỏi lại trước khi đăng xuất lúc đang chạy đơn; đồng ý thì dừng ghi vị trí. Trả true khi được đăng xuất.
Future<bool> confirmLogoutWhileRunning(BuildContext context, RunController controller) async {
  final running = controller.active;
  if (running == null) return true;
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Đang chạy đơn ${running.orderCode}'),
      content: Text(
        'Đang chạy đơn ${running.orderCode}. Đăng xuất sẽ dừng ghi quãng đường; đơn vẫn ở Đang tới cho tới khi '
        'đăng nhập lại và bấm Tới nơi hoặc Hủy xuất phát.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Ở lại')),
        FilledButton(
          key: const Key('logout-while-running'),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Vẫn đăng xuất'),
        ),
      ],
    ),
  );
  if (ok != true) return false;
  await controller.stopForLogout();
  return true;
}
