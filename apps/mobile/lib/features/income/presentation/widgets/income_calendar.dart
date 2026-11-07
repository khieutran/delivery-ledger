import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../app/app_theme.dart';
import 'income_card.dart';

const _weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

/// Lịch của tháng đang chọn. Ngày có đơn có chấm xanh.
class IncomeCalendar extends StatelessWidget {
  const IncomeCalendar({
    super.key,
    required this.year,
    required this.month,
    required this.selectedDay,
    required this.hasDeliveries,
    required this.onDaySelected,
  });

  final int year;
  final int month;
  final DateTime? selectedDay;
  final bool Function(DateTime date) hasDeliveries;
  final ValueChanged<DateTime> onDaySelected;

  @override
  Widget build(BuildContext context) {
    return IncomeCard(
      padding: const EdgeInsets.all(8),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: TableCalendar<void>(
          firstDay: DateTime(year),
          lastDay: DateTime(year, 12, 31),
          focusedDay: DateTime(year, month),
          currentDay: DateTime.now(),
          headerVisible: false,
          startingDayOfWeek: StartingDayOfWeek.monday,
          availableGestures: AvailableGestures.none,
          rowHeight: 46,
          daysOfWeekHeight: 28,
          selectedDayPredicate: (day) => selectedDay != null && isSameDay(selectedDay, day),
          onDaySelected: (selected, _) => onDaySelected(selected),
          daysOfWeekStyle: DaysOfWeekStyle(
            dowTextFormatter: (date, _) => _weekdays[date.weekday - 1],
            weekdayStyle: const TextStyle(fontSize: 13, color: AppPalette.muted),
            weekendStyle: const TextStyle(fontSize: 13, color: AppPalette.muted),
          ),
          calendarStyle: CalendarStyle(
            defaultTextStyle: const TextStyle(color: AppPalette.ink),
            weekendTextStyle: const TextStyle(color: AppPalette.ink),
            outsideTextStyle: const TextStyle(color: AppPalette.border),
            todayDecoration: BoxDecoration(color: OrderStatusStyle.pending.background, shape: BoxShape.circle),
            todayTextStyle: const TextStyle(color: AppPalette.ink, fontWeight: FontWeight.w700),
            selectedDecoration: const BoxDecoration(color: AppPalette.skyBottom, shape: BoxShape.circle),
            selectedTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
          ),
          calendarBuilders: CalendarBuilders(
            markerBuilder: (context, date, _) {
              if (!hasDeliveries(date)) return null;
              return const Positioned(
                bottom: 3,
                child: SizedBox.square(
                  dimension: 6,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: CourierColors.money, shape: BoxShape.circle),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
