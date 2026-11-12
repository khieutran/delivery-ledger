import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../data/order_models.dart';
import 'order_labels.dart';

const _kindLabels = {
  'BEFORE': 'Trước',
  'AFTER': 'Sau',
  'OVERVIEW': 'Toàn cảnh',
  'EXTRA': 'Thêm',
  'TRANSFER': 'Ảnh chuyển khoản',
};

const _methodLabels = {'CASH': 'Tiền mặt', 'TRANSFER': 'Chuyển khoản', 'NONE': 'Không thu thêm'};

/// Mục Hoàn thành trong chi tiết đơn: thanh toán, ảnh báo cáo có nhãn, ảnh chuyển khoản (specs/011 US1).
class CompletionSection extends StatelessWidget {
  const CompletionSection({
    super.key,
    required this.completion,
    required this.dueVnd,
    required this.loadPhoto,
    this.wage,
    this.shiftClosedAt,
    this.reconciliationNumber,
  });

  final OrderCompletionView completion;

  /// Công giao máy chủ tính (US2); null khi chưa có.
  final OrderWageView? wage;
  final int dueVnd;
  final Future<Uint8List> Function(String photoId) loadPhoto;

  /// Giờ chốt ca chứa đơn (US3) và số phiếu đối soát (US4); null khi chưa có.
  final DateTime? shiftClosedAt;
  final int? reconciliationNumber;

  static String _when(DateTime time) {
    final vn = time.toUtc().add(const Duration(hours: 7));
    return '${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')} ${formatDay(vn)}';
  }

  static String _km(int? meters) =>
      meters == null ? '—' : '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

  static String _rate(WageRateView rate) =>
      'Đơn đầu ${Vnd.format(rate.firstOrderVnd)}, đơn sau ${Vnd.format(rate.nextOrderVnd)}, '
      'miễn ${_km(rate.freeMeters).replaceAll(',0 km', ' km')}, ${Vnd.format(rate.perKmVnd)}/km, từ ${formatDay(rate.effectiveFrom)}';

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 180, child: Text(label, style: const TextStyle(color: AdminColors.muted))),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
    return Column(
      key: const Key('completion-section'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row('Hoàn thành lúc', _when(completion.completedAt)),
        row('Cách trả', _methodLabels[completion.method] ?? completion.method),
        row('Còn phải thu', Vnd.format(dueVnd)),
        if (completion.method == 'CASH') row('Tiền mặt đã nhận', Vnd.format(completion.cashVnd)),
        if (completion.method == 'TRANSFER') row('Số tiền chuyển khoản', Vnd.format(completion.transferVnd)),
        if (completion.note.isNotEmpty) row('Lý do lệch', completion.note),
        if (wage case final wage?) ...[
          const Divider(height: 24),
          row('Phí đơn', '${Vnd.format(wage.orderFeeVnd)} (${wage.firstOfDay ? 'đơn đầu trong ngày' : 'đơn sau'})'),
          row('Phí km', wage.missingKm ? '0đ' : '${Vnd.format(wage.kmFeeVnd)} (${_km(wage.meters)})'),
          row('Tổng công', Vnd.format(wage.totalVnd)),
          if (wage.rate case final rate?) row('Mức giá áp dụng', _rate(rate)),
          if (wage.missingKm)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Chip(label: Text('Thiếu km'), backgroundColor: Color(0xFFFDECEA)),
            ),
          if (wage.note.isNotEmpty) row('Ghi chú', wage.note),
        ],
        const Divider(height: 24),
        row('Ca', shiftClosedAt == null ? 'Nhân viên chưa chốt ca' : 'Đã chốt lúc ${_when(shiftClosedAt!)}'),
        row('Đối soát', reconciliationNumber == null ? 'Chờ đối soát' : 'Đã đối soát · phiếu số $reconciliationNumber'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final photo in completion.photos)
              _PhotoTile(key: Key('completion-photo-${photo.id}'), photo: photo, load: loadPhoto),
          ],
        ),
      ],
    );
  }
}

class _PhotoTile extends StatefulWidget {
  const _PhotoTile({super.key, required this.photo, required this.load});

  final CompletionPhotoRef photo;
  final Future<Uint8List> Function(String photoId) load;

  @override
  State<_PhotoTile> createState() => _PhotoTileState();
}

class _PhotoTileState extends State<_PhotoTile> {
  late final Future<Uint8List> _bytes = widget.load(widget.photo.id);

  void _zoom(Uint8List bytes) => showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<Uint8List>(
            future: _bytes,
            builder: (context, snapshot) {
              final bytes = snapshot.data;
              return InkWell(
                onTap: bytes == null ? null : () => _zoom(bytes),
                child: Container(
                  height: 135,
                  decoration: BoxDecoration(
                    color: AdminColors.menPaper,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AdminColors.line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: bytes != null
                      ? Image.memory(bytes, fit: BoxFit.cover, width: 180, height: 135)
                      : snapshot.hasError
                      ? const Text('Không tải được ảnh', style: TextStyle(color: AdminColors.muted))
                      : const SizedBox.square(dimension: 24, child: CircularProgressIndicator(strokeWidth: 2)),
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(_kindLabels[widget.photo.kind] ?? widget.photo.kind, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
