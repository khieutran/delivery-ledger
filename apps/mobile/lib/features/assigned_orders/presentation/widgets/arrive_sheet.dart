import 'package:flutter/material.dart';

import '../../data/track_meter.dart';
import '../controllers/run_controller.dart';

/// Xác nhận Tới nơi: xem ảnh vừa chụp, km GPS và sửa km nếu cần.
/// Trả km đã sửa (mét) hoặc null khi giữ số GPS. Không đóng được khi chưa Lưu vì đã dừng ghi vị trí.
Future<({int? editedMeters})> showArriveSheet(BuildContext context, ArriveDraft draft) async {
  final result = await showModalBottomSheet<int?>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    builder: (context) => _ArriveSheet(draft: draft),
  );
  return (editedMeters: result == null || result == draft.measure.meters ? null : result);
}

class _ArriveSheet extends StatefulWidget {
  const _ArriveSheet({required this.draft});

  final ArriveDraft draft;

  @override
  State<_ArriveSheet> createState() => _ArriveSheetState();
}

class _ArriveSheetState extends State<_ArriveSheet> {
  final _form = GlobalKey<FormState>();
  late final _km = TextEditingController(
    text: widget.draft.measure.meters == null ? '' : formatKm(widget.draft.measure.meters).replaceAll(' km', ''),
  );

  @override
  void dispose() {
    _km.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gps = widget.draft.measure.meters;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Tới nơi', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(widget.draft.photo.bytes, height: 180, fit: BoxFit.cover),
              ),
              const SizedBox(height: 12),
              Text(gps == null ? 'Không có GPS, nhập số km của chặng' : 'Km GPS: ${formatKm(gps)}'),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('arrive-km'),
                controller: _km,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Số km của chặng', suffixText: 'km'),
                validator: (value) => parseKm(value ?? '') == null ? 'Nhập số km từ 0 tới 500' : null,
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('arrive-save'),
                onPressed: () {
                  if (!_form.currentState!.validate()) return;
                  Navigator.pop(context, parseKm(_km.text));
                },
                child: const Text('Lưu Tới nơi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
