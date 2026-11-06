// =============================================================================
// FILE: month_selector.dart
// PURPOSE: Grid of 12 month buttons for income screen
// =============================================================================

import 'package:flutter/material.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/constants/dimensions.dart';
import '../../../../core/constants/strings.dart';

/// MonthSelector - Grid of 12 month buttons
/// 
/// Colors based on time:
/// - Past months: Dark blue, clickable
/// - Current month: Blue, clickable
/// - Future months: Light grey, disabled
class MonthSelector extends StatelessWidget {
  final int selectedYear;
  final int? selectedMonth;
  final Function(int) onMonthSelected;
  final bool Function(int) isMonthPast;
  final bool Function(int) isMonthCurrent;
  final bool Function(int) isMonthFuture;

  const MonthSelector({
    super.key,
    required this.selectedYear,
    required this.selectedMonth,
    required this.onMonthSelected,
    required this.isMonthPast,
    required this.isMonthCurrent,
    required this.isMonthFuture,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.paddingM),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          childAspectRatio: 1.2,
          crossAxisSpacing: AppDimensions.paddingS,
          mainAxisSpacing: AppDimensions.paddingS,
        ),
        itemCount: 12,
        itemBuilder: (context, index) {
          final month = index + 1;
          return _MonthButton(
            month: month,
            label: AppStrings.months[index],
            isSelected: selectedMonth == month,
            isPast: isMonthPast(month),
            isCurrent: isMonthCurrent(month),
            isFuture: isMonthFuture(month),
            onTap: () => onMonthSelected(month),
          );
        },
      ),
    );
  }
}

class _MonthButton extends StatelessWidget {
  final int month;
  final String label;
  final bool isSelected;
  final bool isPast;
  final bool isCurrent;
  final bool isFuture;
  final VoidCallback onTap;

  const _MonthButton({
    required this.month,
    required this.label,
    required this.isSelected,
    required this.isPast,
    required this.isCurrent,
    required this.isFuture,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Determine colors based on state
    Color bgColor;
    Color textColor;
    bool enabled = true;

    if (isSelected) {
      bgColor = AppColors.darkBlue;
      textColor = AppColors.white;
    } else if (isFuture) {
      bgColor = AppColors.lightGrey;
      textColor = AppColors.grey;
      enabled = false;
    } else if (isCurrent) {
      bgColor = AppColors.blue;
      textColor = AppColors.white;
    } else {
      // Past
      bgColor = AppColors.darkBlue.withOpacity(0.8);
      textColor = AppColors.white;
    }

    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppDimensions.radiusS),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.darkBlue.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'T$month',
              style: TextStyle(
                color: textColor,
                fontWeight: FontWeight.bold,
                fontSize: AppDimensions.fontSubtitle,
              ),
            ),
            if (isCurrent)
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Hiện tại',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
