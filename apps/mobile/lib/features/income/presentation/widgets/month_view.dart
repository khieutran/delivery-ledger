import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../controllers/income_controller.dart';
import 'day_view.dart';
import 'month_calendar.dart';

/// Tab con Tháng (specs/012 US2, theo thiết kế Thu Nhập Phase 004): hàng chọn tháng, ô chờ chốt ca, thẻ số liệu,
/// lịch tháng, ca đã chốt. Chỉ đơn đã vào ca đã chốt mới được tính; không có tiền mặt hay chuyển khoản.
class MonthView extends StatelessWidget {
  const MonthView({super.key, required this.controller, required this.onOpenDay});

  final IncomeController controller;

  /// Mở tab con Ngày của một ngày (bấm ngày trên lịch hoặc một ca).
  final ValueChanged<DateTime> onOpenDay;

  @override
  Widget build(BuildContext context) {
    final month = controller.month;
    final selected = controller.selectedMonth;
    final today = controller.today;
    // 6 tháng tính tới tháng hiện tại; xem năm trước thì 6 tháng cuối của năm đó.
    final last = selected.year == today.year ? today.month : 12;
    final recent = [for (var i = 5; i >= 0; i--) DateTime(selected.year, last - i)];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 18),
      children: [
        SizedBox(
          height: 44,
          // Bám phải, tháng mới nhất trước: tháng hiện tại luôn hiện, kéo sang phải để xem tháng cũ hơn.
          child: ListView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            children: [
              for (final item in recent.reversed)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: _MonthChip(
                    key: Key('month-${item.month}'),
                    label: 'T${item.month}',
                    selected: item.year == selected.year && item.month == selected.month,
                    onTap: () => controller.openMonth(item.year, item.month),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (controller.monthOfflineAt case final at?)
          _Card(
            color: AppPalette.noticeSurface,
            child: Text(
              'Chưa có mạng · số liệu lúc ${vnClock(at)}',
              key: const Key('income-offline'),
              style: const TextStyle(color: AppPalette.noticeText),
            ),
          ),
        if (month == null)
          controller.loadingMonth
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              : _Card(
                  child: Text(controller.monthError ?? '', style: const TextStyle(color: AppPalette.errorText)),
                )
        else ...[
          if (month.pendingOrders > 0)
            _Card(
              key: const Key('pending-box'),
              color: const Color(0xFFEAF3FB),
              border: const Color(0xFF8DB8DD),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chờ chốt ca: ${month.pendingOrders} đơn · công tạm ${Vnd.format(month.pendingWageVnd)}',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppPalette.skyBottom),
                  ),
                  const Text(
                    'Chốt ca xong mới cộng vào tháng.',
                    style: TextStyle(fontSize: 13, color: AppPalette.muted),
                  ),
                ],
              ),
            ),
          _Card(
            child: Column(
              children: [
                _Stat('Ngày làm', '${month.dayCount}'),
                _Stat('Đơn hàng', '${month.orderCount}'),
                const Divider(height: 16, color: CourierColors.line),
                _Stat('Phí đơn', Vnd.format(month.orderFeeVnd)),
                _Stat('Phí km', Vnd.format(month.kmFeeVnd)),
              ],
            ),
          ),
          _Card(
            child: MonthCalendar(month: selected, today: today, days: month.days, onOpenDay: onOpenDay),
          ),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Ca đã chốt', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                    Text('${month.shifts.length} ca', style: const TextStyle(color: AppPalette.muted)),
                  ],
                ),
                const SizedBox(height: 6),
                if (month.shifts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Chưa chốt ca nào trong tháng',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppPalette.muted),
                    ),
                  )
                else
                  for (final shift in month.shifts)
                    ShiftLine(
                      shift: shift,
                      showDate: true,
                      onTap: () {
                        final vn = shift.closedAt.toUtc().add(const Duration(hours: 7));
                        onOpenDay(DateTime(vn.year, vn.month, vn.day));
                      },
                    ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _MonthChip extends StatelessWidget {
  const _MonthChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppPalette.skyBottom : const Color(0xFFD6EAF8),
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 60, minHeight: 44),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : AppPalette.ink),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({super.key, required this.child, this.color = Colors.white, this.border = CourierColors.line});

  final Widget child;
  final Color color, border;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: border),
      borderRadius: BorderRadius.circular(18),
    ),
    child: child,
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(fontSize: 16, color: AppPalette.muted)),
        ),
        Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ],
    ),
  );
}
