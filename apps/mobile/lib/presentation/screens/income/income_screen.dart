// =============================================================================
// FILE: income_screen.dart
// PURPOSE: Screen for viewing monthly/daily income
// =============================================================================
//
// LAYOUT:
// - Header: Staff name (dark blue, white text)
// - Body: Year selector, Month grid, Calendar
// - Shows working days with blue circles
// - Click day to see income details
// =============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/dimensions.dart';
import '../../../core/constants/strings.dart';
import '../../widgets/app_header.dart';
import 'income_viewmodel.dart';
import 'widgets/month_selector.dart';

/// IncomeScreen - Shows monthly income overview
class IncomeScreen extends StatefulWidget {
  const IncomeScreen({super.key});

  @override
  State<IncomeScreen> createState() => _IncomeScreenState();
}

class _IncomeScreenState extends State<IncomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<IncomeViewModel>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(title: 'THU NHẬP'),
      backgroundColor: AppColors.white,
      body: Consumer<IncomeViewModel>(
        builder: (context, viewModel, child) {
          return SingleChildScrollView(
            child: Column(
              children: [
                // Year selector
                _buildYearSelector(viewModel),
                
                // Month grid
                MonthSelector(
                  selectedYear: viewModel.selectedYear,
                  selectedMonth: viewModel.selectedMonth,
                  onMonthSelected: viewModel.selectMonth,
                  isMonthPast: viewModel.isMonthPast,
                  isMonthCurrent: viewModel.isMonthCurrent,
                  isMonthFuture: viewModel.isMonthFuture,
                ),
                
                // Monthly summary
                if (viewModel.monthlySummary != null)
                  _buildMonthlySummary(viewModel),
                
                // Calendar (if month selected)
                if (viewModel.selectedMonth != null)
                  _buildCalendar(viewModel),
                
                // Daily details (if day selected)
                if (viewModel.selectedDay != null)
                  _buildDailyDetails(viewModel),
                
                const SizedBox(height: AppDimensions.paddingXL),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Build year selector dropdown
  Widget _buildYearSelector(IncomeViewModel viewModel) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            AppStrings.selectYear,
            style: TextStyle(
              fontSize: AppDimensions.fontBody,
              color: AppColors.darkGrey,
            ),
          ),
          const SizedBox(width: AppDimensions.paddingM),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.paddingM,
              vertical: AppDimensions.paddingXS,
            ),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusS),
              border: Border.all(color: AppColors.darkBlue),
            ),
            child: DropdownButton<int>(
              value: viewModel.selectedYear,
              underline: const SizedBox(),
              icon: const Icon(Icons.arrow_drop_down, color: AppColors.darkBlue),
              items: viewModel.availableYears.map((year) {
                return DropdownMenuItem(
                  value: year,
                  child: Text(
                    year.toString(),
                    style: const TextStyle(
                      fontSize: AppDimensions.fontBody,
                      fontWeight: FontWeight.bold,
                      color: AppColors.darkBlue,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (year) {
                if (year != null) viewModel.selectYear(year);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Build monthly summary card
  Widget _buildMonthlySummary(IncomeViewModel viewModel) {
    final summary = viewModel.monthlySummary!;
    
    return Container(
      margin: const EdgeInsets.all(AppDimensions.paddingM),
      padding: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            '${viewModel.getMonthName(summary.month)} ${summary.year}',
            style: const TextStyle(
              fontSize: AppDimensions.fontTitle,
              fontWeight: FontWeight.bold,
              color: AppColors.darkBlue,
            ),
          ),
          const SizedBox(height: AppDimensions.paddingM),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _SummaryItem(
                icon: Icons.calendar_today,
                label: 'Ngày làm',
                value: '${summary.workingDays}',
              ),
              _SummaryItem(
                icon: Icons.shopping_bag,
                label: 'Đơn hàng',
                value: '${summary.totalOrders}',
              ),
            ],
          ),
          const Divider(height: AppDimensions.paddingL),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _SummaryItem(
                icon: Icons.receipt,
                label: 'Phí đơn',
                value: viewModel.formatCurrency(summary.totalOrderFee),
                valueColor: AppColors.blue,
              ),
              _SummaryItem(
                icon: Icons.directions_car,
                label: 'Phí km',
                value: viewModel.formatCurrency(summary.totalDistanceFee),
                valueColor: AppColors.warning,
              ),
              _SummaryItem(
                icon: Icons.volunteer_activism,
                label: 'Tiền tip',
                value: viewModel.formatCurrency(summary.totalTip),
                valueColor: AppColors.success,
              ),
            ],
          ),
          const Divider(height: AppDimensions.paddingL),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.account_balance_wallet, color: AppColors.darkBlue),
              const SizedBox(width: AppDimensions.paddingS),
              const Text(
                'TỔNG THU NHẬP:',
                style: TextStyle(
                  fontSize: AppDimensions.fontBody,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: AppDimensions.paddingS),
              Text(
                viewModel.formatCurrency(summary.totalIncome),
                style: const TextStyle(
                  fontSize: AppDimensions.fontLargeHeader,
                  fontWeight: FontWeight.bold,
                  color: AppColors.darkBlue,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build calendar
  Widget _buildCalendar(IncomeViewModel viewModel) {
    final focusedDay = viewModel.selectedMonth != null
        ? DateTime(viewModel.selectedYear, viewModel.selectedMonth!)
        : DateTime.now();

    return Container(
      margin: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TableCalendar(
        firstDay: DateTime(viewModel.selectedYear, 1, 1),
        lastDay: DateTime(viewModel.selectedYear, 12, 31),
        focusedDay: focusedDay,
        currentDay: DateTime.now(),
        selectedDayPredicate: (day) {
          return viewModel.selectedDay != null &&
              isSameDay(viewModel.selectedDay!, day);
        },
        onDaySelected: (selectedDay, focusedDay) {
          viewModel.selectDay(selectedDay);
        },
        calendarFormat: CalendarFormat.month,
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: TextStyle(
            fontSize: AppDimensions.fontTitle,
            fontWeight: FontWeight.bold,
            color: AppColors.darkBlue,
          ),
        ),
        calendarStyle: CalendarStyle(
          // Today styling
          todayDecoration: BoxDecoration(
            color: AppColors.blue.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          todayTextStyle: const TextStyle(
            color: AppColors.darkBlue,
            fontWeight: FontWeight.bold,
          ),
          // Selected day styling
          selectedDecoration: const BoxDecoration(
            color: AppColors.darkBlue,
            shape: BoxShape.circle,
          ),
          selectedTextStyle: const TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.bold,
          ),
          // Default day styling
          defaultTextStyle: const TextStyle(color: AppColors.black),
          weekendTextStyle: const TextStyle(color: AppColors.error),
          outsideTextStyle: const TextStyle(color: AppColors.grey),
        ),
        calendarBuilders: CalendarBuilders(
          // Custom builder for days with deliveries
          markerBuilder: (context, date, events) {
            if (viewModel.hasDeliveries(date)) {
              return Positioned(
                bottom: 1,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.blue,
                    shape: BoxShape.circle,
                  ),
                ),
              );
            }
            return null;
          },
        ),
      ),
    );
  }

  /// Build daily details
  Widget _buildDailyDetails(IncomeViewModel viewModel) {
    final deliveries = viewModel.dailyDeliveries;
    final breakdown = viewModel.dailyBreakdown;

    return Container(
      margin: const EdgeInsets.all(AppDimensions.paddingM),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        boxShadow: [
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(AppDimensions.paddingM),
            decoration: const BoxDecoration(
              color: AppColors.darkBlue,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppDimensions.radiusM),
                topRight: Radius.circular(AppDimensions.radiusM),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Ngày ${viewModel.formatDate(viewModel.selectedDay!)}',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: AppDimensions.fontSubtitle,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.white),
                  onPressed: viewModel.clearSelectedDay,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
          
          // Deliveries list
          if (deliveries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(AppDimensions.paddingM),
              child: Center(
                child: Text(
                  'Không có đơn giao trong ngày này',
                  style: TextStyle(color: AppColors.grey),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: deliveries.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final delivery = deliveries[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: delivery.isFirstOrder
                        ? AppColors.success
                        : AppColors.blue,
                    child: Text(
                      '#${delivery.orderSequence}',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    delivery.snapshotCustomerName ?? 'Khách hàng',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(delivery.snapshotTemplateName ?? 'Gói cúng'),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        viewModel.formatCurrency(delivery.totalIncome),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.darkBlue,
                        ),
                      ),
                      Text(
                        '${delivery.distanceKm.toStringAsFixed(1)}km',
                        style: const TextStyle(
                          fontSize: AppDimensions.fontCaption,
                          color: AppColors.grey,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          
          // Total
          if (breakdown != null)
            Container(
              padding: const EdgeInsets.all(AppDimensions.paddingM),
              decoration: const BoxDecoration(
                color: AppColors.veryLightBlue,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(AppDimensions.radiusM),
                  bottomRight: Radius.circular(AppDimensions.radiusM),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'TỔNG NGÀY:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: AppDimensions.fontSubtitle,
                    ),
                  ),
                  Text(
                    viewModel.formatCurrency(breakdown.totalIncome),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: AppDimensions.fontTitle,
                      color: AppColors.darkBlue,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Summary item widget
class _SummaryItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryItem({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppColors.grey, size: AppDimensions.iconM),
        const SizedBox(height: AppDimensions.paddingXS),
        Text(
          label,
          style: const TextStyle(
            fontSize: AppDimensions.fontCaption,
            color: AppColors.grey,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: AppDimensions.fontBody,
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppColors.black,
          ),
        ),
      ],
    );
  }
}
