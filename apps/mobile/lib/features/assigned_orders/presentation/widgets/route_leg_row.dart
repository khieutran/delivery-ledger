import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';

const _warningLabels = {
  LegWarning.near: 'Sát giờ',
  LegWarning.outOfOrder: 'Sai thứ tự giờ',
  LegWarning.sameAddress: 'Cùng địa chỉ',
};

/// Dòng chặng phía trên mỗi đơn: đi từ đâu, cách bao lâu, cảnh báo và nút Chỉ đường.
class RouteLegRow extends StatelessWidget {
  const RouteLegRow({
    super.key,
    required this.index,
    required this.leg,
    required this.companyName,
    required this.onDirections,
    this.onReject,
  });

  final int index;
  final RouteLeg leg;
  final String companyName;
  final VoidCallback onDirections;

  /// Có khi chặng Sát giờ: trả đơn này về quản lý với lý do gợi ý.
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final from = leg.from;
    final origin = from == null ? (companyName.trim().isEmpty ? 'Từ công ty' : 'Từ $companyName') : 'Từ ${from.code}';
    final gap = leg.gapMinutes;
    final warning = leg.warning;
    final serious = warning == LegWarning.near || warning == LegWarning.outOfOrder;
    final color = serious ? AppPalette.errorText : AppPalette.noticeText;
    return Container(
      key: Key('route-leg-${leg.to.id}'),
      padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
      decoration: BoxDecoration(
        color: warning == null ? AppPalette.surface : (serious ? AppPalette.errorSurface : AppPalette.noticeSurface),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CourierColors.line),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.route_outlined, size: 18, color: AppPalette.muted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  gap == null || from == null ? origin : '$origin · cách $gap phút',
                  style: const TextStyle(color: AppPalette.ink, fontSize: 15),
                ),
              ),
            ],
          ),
          if (warning != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(serious ? Icons.warning_amber_rounded : Icons.info_outline, size: 18, color: color),
                const SizedBox(width: 4),
                Text(
                  _warningLabels[warning]!,
                  key: Key('route-warning-${leg.to.id}'),
                  style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          if (onReject != null)
            TextButton(
              key: Key('route-reject-${leg.to.id}'),
              onPressed: onReject,
              style: TextButton.styleFrom(foregroundColor: CourierColors.end, minimumSize: const Size(44, 44)),
              child: const Text('Từ chối'),
            ),
          TextButton.icon(
            key: Key('route-directions-${leg.to.id}'),
            onPressed: onDirections,
            style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
            icon: const Icon(Icons.directions_outlined, size: 20),
            label: const Text('Chỉ đường'),
          ),
        ],
      ),
    );
  }
}
