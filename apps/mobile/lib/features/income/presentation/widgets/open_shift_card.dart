import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../../shift/data/shift_repository.dart';
import '../../../shift/presentation/controllers/shift_controller.dart';

/// Khối Ca đang mở ở tab Thu nhập (specs/012 US1): ba số do máy chủ tính, thanh chia, nút Chốt ca.
/// Đây là chỗ duy nhất trong tab Thu nhập có tiền mặt (FR-003).
class OpenShiftCard extends StatelessWidget {
  const OpenShiftCard({super.key, required this.controller, this.onClosed, this.showOffline = true});

  final ShiftController controller;

  /// Hiện dòng "Chưa có mạng · số liệu lúc …" trong thẻ; tắt khi trang chứa thẻ đã báo mất mạng.
  final bool showOffline;

  /// Gọi sau khi chốt ca thành công, để tab Thu nhập tải lại ngày và tháng.
  final VoidCallback? onClosed;

  static String _clock(DateTime time) {
    final vn = time.toUtc().add(const Duration(hours: 7));
    return '${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _close(BuildContext context, OpenShift open) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Chốt ca với ${open.orders.length} đơn?'),
        content: const Text('Sau khi chốt, số tiền của các đơn trong ca được khóa để quản lý đối soát.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Quay lại')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Chốt ca')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final shift = await controller.close();
    if (shift == null) return;
    onClosed?.call();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          shift.dueVnd >= 0
              ? 'Đã chốt ca: phải nộp ${Vnd.format(shift.dueVnd)}'
              : 'Đã chốt ca: công ty trả bạn ${Vnd.format(-shift.dueVnd)}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final open = controller.open;
        return Container(
          key: const Key('open-shift'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white, Color(0xFFEEF5FC)],
            ),
            border: Border.all(color: const Color(0xFFBFD6EC), width: 1.5),
            borderRadius: BorderRadius.circular(18),
          ),
          child: open == null ? _empty() : _body(context, open),
        );
      },
    );
  }

  Widget _empty() {
    if (controller.loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Text(
      controller.error ?? 'Chưa tải được ca làm',
      key: const Key('shift-error'),
      style: const TextStyle(color: AppPalette.errorText),
    );
  }

  Widget _body(BuildContext context, OpenShift open) {
    final reason = controller.blockedReason;
    final negative = open.dueVnd < 0;
    // Tiền mặt = công giữ lại + phần nộp công ty; công lớn hơn tiền mặt thì cả thanh là công.
    final total = (open.wageVnd + (open.dueVnd > 0 ? open.dueVnd : 0)).clamp(1, 1 << 62);
    Widget tile(String key, String label, int value) => Expanded(
      child: Container(
        key: Key(key),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(color: const Color(0xFFF4F8FC), borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 13, color: AppPalette.muted)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(Vnd.format(value), style: brandSerif(fontSize: 24, color: AppPalette.ink)),
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('Ca đang mở', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFFD9E2F8), borderRadius: BorderRadius.circular(20)),
              child: Text(
                '${open.orders.length} đơn chưa chốt',
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppPalette.primary),
              ),
            ),
          ],
        ),
        if (controller.offlineAt case final at? when showOffline) ...[
          const SizedBox(height: 8),
          Text(
            'Chưa có mạng · số liệu lúc ${_clock(at)}',
            key: const Key('shift-offline'),
            style: const TextStyle(color: AppPalette.noticeText, fontSize: 13),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            tile('shift-cash', 'Tiền mặt đã nhận', open.cashVnd),
            const SizedBox(width: 8),
            tile('shift-wage', 'Tiền công', open.wageVnd),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          key: const Key('shift-due'),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: negative ? CourierColors.start : AppPalette.skyBottom,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  negative ? 'Công ty trả bạn' : 'Tiền phải nộp',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(Vnd.format(open.dueVnd.abs()), style: brandSerif(fontSize: 30, color: Colors.white)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          key: const Key('shift-split'),
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            height: 10,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: open.wageVnd.clamp(0, total),
                  child: const ColoredBox(color: Color(0xFF8EC5A0)),
                ),
                Expanded(
                  flex: open.dueVnd.clamp(0, total),
                  child: const ColoredBox(color: AppPalette.skyBottom),
                ),
                Expanded(
                  flex: (total - open.wageVnd - open.dueVnd.clamp(0, total)).clamp(0, total),
                  child: const ColoredBox(color: CourierColors.line),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Wrap(
          spacing: 14,
          children: [
            _Legend(color: Color(0xFF8EC5A0), label: 'Công giữ lại'),
            _Legend(color: AppPalette.skyBottom, label: 'Nộp công ty'),
          ],
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const Key('shift-close'),
          onPressed: reason != null || controller.closing ? null : () => _close(context, open),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: CourierColors.start,
            textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          icon: const Icon(Icons.check),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(open.orders.isEmpty ? 'Chốt ca' : 'Chốt ca (${open.orders.length} đơn)'),
          ),
        ),
        if (reason != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              reason,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppPalette.errorText, fontSize: 13),
            ),
          ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
      ),
      const SizedBox(width: 5),
      Text(label, style: const TextStyle(fontSize: 12, color: AppPalette.muted)),
    ],
  );
}
