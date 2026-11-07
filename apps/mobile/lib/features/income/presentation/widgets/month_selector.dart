import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';

/// Dãy tháng cuộn ngang. Tháng chưa tới không chọn được.
class MonthSelector extends StatefulWidget {
  const MonthSelector({super.key, required this.selectedMonth, required this.isFuture, required this.onSelected});

  final int? selectedMonth;
  final bool Function(int month) isFuture;
  final ValueChanged<int> onSelected;

  @override
  State<MonthSelector> createState() => _MonthSelectorState();
}

class _MonthSelectorState extends State<MonthSelector> {
  static const _itemWidth = 64.0;
  static const _gap = 8.0;

  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void didUpdateWidget(MonthSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedMonth != widget.selectedMonth) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
    }
  }

  /// Đưa tháng đang chọn vào giữa dãy.
  void _reveal() {
    final month = widget.selectedMonth;
    if (month == null || !_scroll.hasClients) return;
    final position = _scroll.position;
    final target = (month - 1) * (_itemWidth + _gap) - (position.viewportDimension - _itemWidth) / 2 + 16;
    _scroll.jumpTo(target.clamp(position.minScrollExtent, position.maxScrollExtent));
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 12,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (context, index) {
          final month = index + 1;
          return _MonthChip(
            key: Key('month-$month'),
            month: month,
            selected: widget.selectedMonth == month,
            onTap: widget.isFuture(month) ? null : () => widget.onSelected(month),
          );
        },
      ),
    );
  }
}

class _MonthChip extends StatelessWidget {
  const _MonthChip({super.key, required this.month, required this.selected, required this.onTap});

  final int month;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Color background;
    final Color foreground;
    if (selected) {
      background = AppPalette.skyBottom;
      foreground = Colors.white;
    } else if (onTap == null) {
      background = CourierColors.line;
      foreground = AppPalette.muted;
    } else {
      background = OrderStatusStyle.pending.background;
      foreground = AppPalette.ink;
    }
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: 'Tháng $month',
      excludeSemantics: true,
      child: SizedBox(
        width: _MonthSelectorState._itemWidth,
        child: Material(
          color: background,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Center(
              child: Text(
                'T$month',
                style: TextStyle(color: foreground, fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
