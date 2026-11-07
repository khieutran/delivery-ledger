import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../core/utils/fee_calculator.dart';
import '../../../../shared/widgets/gradient_header.dart';
import '../../../../shared/widgets/state_view.dart';
import '../controllers/income_viewmodel.dart';
import '../widgets/day_income.dart';
import '../widgets/income_calendar.dart';
import '../widgets/month_selector.dart';
import '../widgets/month_summary.dart';

class IncomePage extends StatefulWidget {
  const IncomePage({super.key});

  @override
  State<IncomePage> createState() => _IncomePageState();
}

class _IncomePageState extends State<IncomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<IncomeViewModel>().initialize();
    });
  }

  Widget _buildHeader(IncomeViewModel viewModel) {
    final summary = viewModel.monthlySummary;
    return GradientHeader(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('THU NHẬP', style: brandSerif(fontSize: 30, color: Colors.white)),
              ),
              DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: viewModel.selectedYear,
                  dropdownColor: AppPalette.skyBottom,
                  iconEnabledColor: Colors.white,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                  items: [
                    for (final year in viewModel.availableYears) DropdownMenuItem(value: year, child: Text('$year')),
                  ],
                  onChanged: (year) {
                    if (year != null) viewModel.selectYear(year);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Tổng tháng ${viewModel.selectedMonth ?? ''}',
            style: const TextStyle(color: Colors.white, fontSize: 15),
          ),
          FittedBox(
            key: const Key('income-total'),
            fit: BoxFit.scaleDown,
            child: Text(
              FeeCalculator.formatCurrency(summary?.totalIncome ?? 0),
              style: brandSerif(fontSize: 46, color: Colors.white, height: 1.15),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<IncomeViewModel>();
    final summary = viewModel.monthlySummary;
    final month = viewModel.selectedMonth;
    final day = viewModel.selectedDay;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(viewModel),
          Expanded(
            child: viewModel.hasError
                ? StateView.error(
                    message: viewModel.errorMessage ?? 'Không thể tải thu nhập',
                    onRetry: viewModel.refresh,
                  )
                : ListView(
                    padding: const EdgeInsets.only(top: 12, bottom: 16),
                    children: [
                      MonthSelector(
                        selectedMonth: month,
                        isFuture: viewModel.isMonthFuture,
                        onSelected: viewModel.selectMonth,
                      ),
                      if (summary != null) MonthSummary(summary: summary, money: FeeCalculator.formatCurrency),
                      if (month != null)
                        IncomeCalendar(
                          year: viewModel.selectedYear,
                          month: month,
                          selectedDay: day,
                          hasDeliveries: viewModel.hasDeliveries,
                          onDaySelected: viewModel.selectDay,
                        ),
                      if (day != null)
                        DayIncome(
                          day: day,
                          deliveries: viewModel.dailyDeliveries,
                          total: viewModel.dailyBreakdown?.totalIncome,
                          money: FeeCalculator.formatCurrency,
                          onClose: viewModel.clearSelectedDay,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
