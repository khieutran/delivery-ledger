import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../data/staff_route_repository.dart';

/// Giờ Việt Nam HH:mm, không theo múi giờ của máy.
String _vnTime(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  return '${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')}';
}

/// "3,4 km" từ số mét.
String formatKm(int meters) {
  final tenths = (meters / 100).round();
  return '${tenths ~/ 10},${tenths % 10} km';
}

/// Đọc km quản lý gõ ("4,1" hoặc "4.1") ra mét; ngoài 0–500 km thì null.
int? parseKm(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  if (value == null || value < 0 || value > 500) return null;
  return (value * 1000).round();
}

/// Phần chạy đơn của một điểm dừng trên tuyến: giờ xuất phát, giờ tới, km, nhãn trễ, ảnh, sửa km.
class RunDetails extends StatelessWidget {
  const RunDetails({
    super.key,
    required this.stop,
    required this.repository,
    required this.openUrl,
    required this.onChanged,
  });

  final StaffRouteStop stop;
  final StaffRouteRepository repository;
  final Future<bool> Function(Uri uri) openUrl;

  /// Gọi sau khi sửa km để tải lại tuyến.
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final run = stop.run;
    final late = switch (stop.late) {
      'LATE' => 'Trễ',
      'SOON' => 'Sắp trễ',
      _ => (stop.arrivedLateMinutes ?? 0) > 0 ? 'Tới trễ ${stop.arrivedLateMinutes} phút' : null,
    };
    if (run == null && late == null) return const SizedBox.shrink();
    final arrivedAt = run?.arrivedAt;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
        spacing: 10,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (run != null && arrivedAt != null) ...[
            Text('Xuất phát ${_vnTime(run.startedAt)} · Tới ${_vnTime(arrivedAt)}'),
            Text(_kmText(run), style: const TextStyle(fontWeight: FontWeight.w700)),
          ] else if (run != null)
            Text('Đang tới · xuất phát ${_vnTime(run.startedAt)}', style: const TextStyle(color: AdminColors.lamDeep)),
          if (late != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                border: Border.all(color: AdminColors.son),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(late, style: const TextStyle(color: AdminColors.son, fontWeight: FontWeight.w700)),
            ),
          if (run != null && run.hasPhoto)
            TextButton.icon(
              key: Key('run-photo-${run.id}'),
              onPressed: () => _showPhoto(context, run),
              icon: const Icon(Icons.image_outlined, size: 18),
              label: const Text('Xem ảnh'),
            ),
          if (run != null && arrivedAt != null)
            TextButton.icon(
              key: Key('run-edit-km-${run.id}'),
              onPressed: () => _editKm(context, run),
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text('Sửa km'),
            ),
        ],
      ),
    );
  }

  String _kmText(StaffRun run) {
    final gps = run.gpsMeters;
    final edited = run.editedMeters;
    if (edited != null) return gps == null ? '${formatKm(edited)} (không có GPS)' : '${formatKm(edited)} (GPS ${formatKm(gps)})';
    return gps == null ? 'Không có GPS' : formatKm(gps);
  }

  Future<void> _showPhoto(BuildContext context, StaffRun run) => showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FutureBuilder(
            future: repository.photo(run.id),
            builder: (context, snapshot) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (snapshot.hasData)
                  Flexible(child: Image.memory(snapshot.data!, key: const Key('arrival-photo'), fit: BoxFit.contain))
                else if (snapshot.hasError)
                  const Text('Không tải được ảnh, vui lòng thử lại', style: TextStyle(color: AdminColors.son))
                else
                  const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
                const SizedBox(height: 8),
                if (run.photoTakenAt != null) Text('Chụp lúc ${_vnTime(run.photoTakenAt!)}'),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  children: [
                    if (run.photoLat != null && run.photoLng != null)
                      OutlinedButton.icon(
                        key: const Key('photo-location'),
                        onPressed: () => openUrl(
                          Uri.https('www.google.com', '/maps/search/', {
                            'api': '1',
                            'query': '${run.photoLat},${run.photoLng}',
                          }),
                        ),
                        icon: const Icon(Icons.place_outlined),
                        label: const Text('Mở vị trí chụp'),
                      ),
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> _editKm(BuildContext context, StaffRun run) async {
    final result = await showDialog<({int meters, String reason})>(
      context: context,
      builder: (_) => _EditKmDialog(run: run),
    );
    if (result == null) return;
    try {
      await repository.editKm(run.id, result.meters, result.reason);
      await onChanged();
    } on ApiException catch (error) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

/// Hộp sửa km của quản lý: số km và lý do bắt buộc.
class _EditKmDialog extends StatefulWidget {
  const _EditKmDialog({required this.run});

  final StaffRun run;

  @override
  State<_EditKmDialog> createState() => _EditKmDialogState();
}

class _EditKmDialogState extends State<_EditKmDialog> {
  final _form = GlobalKey<FormState>();
  late final _km = TextEditingController(
    text: () {
      final meters = widget.run.editedMeters ?? widget.run.gpsMeters;
      return meters == null ? '' : formatKm(meters).replaceAll(' km', '');
    }(),
  );
  final _reason = TextEditingController();

  @override
  void dispose() {
    _km.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Sửa km của chặng'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('edit-km-field'),
              controller: _km,
              decoration: const InputDecoration(labelText: 'Số km', suffixText: 'km'),
              validator: (value) => parseKm(value ?? '') == null ? 'Nhập số km từ 0 tới 500' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('edit-km-reason'),
              controller: _reason,
              decoration: const InputDecoration(labelText: 'Lý do sửa'),
              validator: (value) {
                final length = (value ?? '').trim().length;
                return length < 3 || length > 200 ? 'Lý do từ 3 tới 200 ký tự' : null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(
          key: const Key('edit-km-save'),
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            Navigator.pop(context, (meters: parseKm(_km.text)!, reason: _reason.text.trim()));
          },
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}
