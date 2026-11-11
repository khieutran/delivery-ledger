import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';

const _warningLabels = {
  LegWarning.near: 'Sát giờ',
  LegWarning.outOfOrder: 'Sai thứ tự giờ',
  LegWarning.sameAddress: 'Cùng địa chỉ',
};

/// Dòng chặng trong thẻ của mục Đơn lên tuyến: đi từ đâu, cách bao lâu, cảnh báo.
/// Nằm trên nền thẻ đậm nên chữ trắng, cảnh báo là nhãn nền trắng chữ đỏ.
class RouteLegRow extends StatelessWidget {
  const RouteLegRow({super.key, required this.leg, required this.companyName, this.onReject, this.onLight = false});

  final RouteLeg leg;
  final String companyName;

  /// Có khi chặng Sát giờ: trả đơn này về quản lý với lý do gợi ý.
  final VoidCallback? onReject;

  /// Nằm trên nền sáng (màn Xem tuyến) thì chữ màu mực.
  final bool onLight;

  @override
  Widget build(BuildContext context) {
    final warning = leg.warning;
    final serious = warning == LegWarning.near || warning == LegWarning.outOfOrder;
    return Container(
      key: Key('route-leg-${leg.to.id}'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
      decoration: BoxDecoration(
        color: onLight ? AppPalette.noticeSurface : Colors.white.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.subdirectory_arrow_right, size: 18, color: onLight ? AppPalette.ink : Colors.white),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  legLabel(leg, companyName: companyName),
                  style: TextStyle(color: onLight ? AppPalette.ink : Colors.white, fontSize: 15),
                ),
              ),
            ],
          ),
          if (warning != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: AppPalette.surface, borderRadius: BorderRadius.circular(8)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    serious ? Icons.warning_amber_rounded : Icons.info_outline,
                    size: 16,
                    color: serious ? AppPalette.errorText : AppPalette.noticeText,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _warningLabels[warning]!,
                    key: Key('route-warning-${leg.to.id}'),
                    style: TextStyle(
                      color: serious ? AppPalette.errorText : AppPalette.noticeText,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          if (onReject != null)
            OutlinedButton(
              key: Key('route-reject-${leg.to.id}'),
              onPressed: onReject,
              style: OutlinedButton.styleFrom(
                foregroundColor: CourierColors.end,
                backgroundColor: AppPalette.surface,
                side: const BorderSide(color: CourierColors.end),
                minimumSize: const Size(44, 40),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text('Từ chối'),
            ),
        ],
      ),
    );
  }
}
