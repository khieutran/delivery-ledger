import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../../../shared/formatters.dart';
import '../../../shift/presentation/controllers/shift_controller.dart';
import '../../data/income_models.dart';
import '../controllers/income_controller.dart';
import 'open_shift_card.dart';

const _weekdays = ['Thứ Hai', 'Thứ Ba', 'Thứ Tư', 'Thứ Năm', 'Thứ Sáu', 'Thứ Bảy', 'Chủ nhật'];

/// Giờ Việt Nam `HH:mm`.
String vnClock(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  return '${vn.hour.toString().padLeft(2, '0')}:${vn.minute.toString().padLeft(2, '0')}';
}

/// Số km một chữ số thập phân, dấu phẩy: 17200 → "17,2".
String kmText(int meters) => (meters / 1000).toStringAsFixed(1).replaceAll('.', ',').replaceAll(',0', '');

/// Tab con Ngày (specs/012 US1): lùi/tiến ngày, Ca đang mở (hôm nay), đơn hoàn thành kèm công, ca đã chốt trong ngày.
class DayView extends StatelessWidget {
  const DayView({super.key, required this.controller, this.shift, this.unsent});

  final IncomeController controller;

  /// Ca làm; có thì hôm nay hiện khối Ca đang mở và nút Chốt ca.
  final ShiftController? shift;

  /// Đơn đã bấm hoàn thành trên máy mà chưa gửi (chỉ hiện ở hôm nay).
  final List<UnsentIncome> Function()? unsent;

  @override
  Widget build(BuildContext context) {
    final selected = controller.selectedDay;
    final day = controller.day;
    final today = controller.isToday;
    final shift = this.shift;
    final pendingOnDevice = today ? unsent?.call() ?? const <UnsentIncome>[] : const <UnsentIncome>[];
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('income-prev'),
              tooltip: 'Ngày trước',
              onPressed: () => controller.moveDay(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${today ? 'Hôm nay' : _weekdays[selected.weekday - 1]}, ${formatDate(selected)}',
                      style: brandSerif(fontSize: 21, color: AppPalette.ink),
                    ),
                  ),
                  Text(
                    LunarDate.fromSolar(selected).label,
                    style: const TextStyle(fontSize: 13, color: AppPalette.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              key: const Key('income-next'),
              tooltip: 'Ngày sau',
              onPressed: controller.canNextDay ? () => controller.moveDay(1) : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        if (controller.dayOfflineAt case final at?)
          _Notice('Chưa có mạng · số liệu lúc ${vnClock(at)}', key: const Key('income-offline')),
        if (today && shift != null) ...[
          const SizedBox(height: 8),
          // Trang đã báo mất mạng ở trên thì thẻ ca không lặp lại dòng đó.
          OpenShiftCard(controller: shift, onClosed: controller.refresh, showOffline: controller.dayOfflineAt == null),
        ],
        const SizedBox(height: 12),
        if (day == null)
          controller.loadingDay
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              : _Box(
                  child: Text(controller.dayError ?? '', style: const TextStyle(color: AppPalette.errorText)),
                )
        else ...[
          _Box(
            title: 'Đơn hoàn thành',
            badge: _badge(day, pendingOnDevice.length),
            pending: day.pending || pendingOnDevice.isNotEmpty,
            child: day.orders.isEmpty && pendingOnDevice.isEmpty
                ? const _Empty('Không có đơn hoàn thành trong ngày.')
                : Column(
                    children: [
                      for (final (index, order) in day.orders.indexed) _OrderRow(index: index + 1, order: order),
                      for (final (index, order) in pendingOnDevice.indexed)
                        _UnsentRow(index: day.orders.length + index + 1, order: order),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          _Box(
            title: 'Ca đã chốt trong ngày',
            child: day.shifts.isEmpty
                ? _Empty(today ? 'Chưa chốt ca nào hôm nay.' : 'Không có ca chốt trong ngày.')
                : Column(children: [for (final item in day.shifts) ShiftLine(shift: item)]),
          ),
        ],
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 4),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: AppPalette.noticeSurface, borderRadius: BorderRadius.circular(12)),
    child: Text(text, style: const TextStyle(color: AppPalette.noticeText)),
  );
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(color: AppPalette.muted),
    ),
  );
}

/// Nhãn khung Đơn hoàn thành: tổng đơn và công; còn đơn chưa chốt ca thì ghi số đơn đó,
/// riêng khi cả ngày chưa chốt ca thì chỉ ghi "chờ chốt ca".
String _badge(IncomeDay day, int unsentCount) {
  final total = day.orders.length + unsentCount;
  final waiting = day.orders.where((order) => !order.closed).length + unsentCount;
  final head = '$total đơn · ${Vnd.format(day.wageVnd)}';
  if (waiting == 0) return head;
  return waiting == total ? '$head · chờ chốt ca' : '$head · $waiting chờ chốt ca';
}

/// Khung trắng bo tròn có tiêu đề và nhãn; nhãn viền nét đứt khi còn đơn chờ chốt ca.
class _Box extends StatelessWidget {
  const _Box({required this.child, this.title, this.badge, this.pending = false});

  final Widget child;
  final String? title, badge;
  final bool pending;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: CourierColors.line),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(title!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: pending ? const Color(0xFFEAF3FB) : CourierColors.doneTag,
                      border: pending ? Border.all(color: AppPalette.primary) : null,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badge!,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: pending ? AppPalette.primary : CourierColors.doneTagText,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        child,
      ],
    ),
  );
}

class _Number extends StatelessWidget {
  const _Number(this.value);

  final int value;

  @override
  Widget build(BuildContext context) => Container(
    width: 30,
    height: 30,
    alignment: Alignment.center,
    decoration: const BoxDecoration(color: AppPalette.skyBottom, shape: BoxShape.circle),
    child: Text(
      '$value',
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
    ),
  );
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.index, required this.order});

  final int index;
  final IncomeOrder order;

  String get _split {
    final fee = '${order.firstOfDay ? 'Đơn đầu' : 'Đơn sau'} ${Vnd.format(order.orderFeeVnd)}';
    if (order.kmFeeVnd == 0) return fee;
    final km = order.meters == null ? '' : ' (${kmText(order.meters!)} km)';
    return '$fee + km ${Vnd.format(order.kmFeeVnd)}$km';
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Number(index),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(order.customerName, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              Text(order.code, style: const TextStyle(fontSize: 13, color: AppPalette.muted)),
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFF4F8FC), borderRadius: BorderRadius.circular(8)),
                child: Text(_split, style: const TextStyle(fontSize: 12.5, color: AppPalette.muted)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(Vnd.format(order.wageVnd), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

class _UnsentRow extends StatelessWidget {
  const _UnsentRow({required this.index, required this.order});

  final int index;
  final UnsentIncome order;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Number(index),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(order.customerName, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
              Text(order.code, style: const TextStyle(fontSize: 13, color: AppPalette.muted)),
            ],
          ),
        ),
        const Text('công tính sau khi gửi', style: TextStyle(fontSize: 13, color: AppPalette.noticeText)),
      ],
    ),
  );
}

/// Một ca đã chốt: giờ chốt, số đơn, công, nhãn đối soát. Dùng ở tab Ngày và tab Tháng.
class ShiftLine extends StatelessWidget {
  const ShiftLine({super.key, required this.shift, this.showDate = false, this.onTap});

  final IncomeShift shift;
  final bool showDate;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final vn = shift.closedAt.toUtc().add(const Duration(hours: 7));
    final date = '${vn.day.toString().padLeft(2, '0')}/${vn.month.toString().padLeft(2, '0')}';
    final title = showDate
        ? '$date · ${vnClock(shift.closedAt)} · ${shift.orderCount} đơn'
        : 'Chốt lúc ${vnClock(shift.closedAt)} · ${shift.orderCount} đơn';
    final tag = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: shift.reconciled ? CourierColors.doneTag : AppPalette.noticeSurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        shift.reconciled ? 'Đã đối soát' : 'Chờ đối soát',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: shift.reconciled ? CourierColors.doneTagText : AppPalette.noticeText,
        ),
      ),
    );
    final text = [
      Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      Text('Công ${Vnd.format(shift.wageVnd)}', style: const TextStyle(fontSize: 13, color: AppPalette.muted)),
    ];
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(
              shift.reconciled ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 18,
              color: shift.reconciled ? CourierColors.start : AppPalette.skyBottom,
            ),
            const SizedBox(width: 10),
            Expanded(
              // Màn hẹp hoặc chữ to: nhãn đối soát xuống dưới, không ép chữ ca thành cột hẹp.
              child: LayoutBuilder(
                builder: (context, box) => box.maxWidth < 240
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [...text, const SizedBox(height: 4), tag],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: text),
                          ),
                          const SizedBox(width: 8),
                          tag,
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
