// =============================================================================
// FILE: status_badge.dart
// PURPOSE: Reusable status badge component for order states
// =============================================================================

import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../core/theme/design_tokens.dart';

/// Order status enumeration
enum OrderStatus {
  pending,    // Chờ Giao
  inProgress, // Đang Giao
  completed,  // Đã Giao
}

/// StatusBadge - Displays order delivery status
/// 
/// Usage:
/// ```dart
/// StatusBadge(status: OrderStatus.pending)
/// StatusBadge(status: OrderStatus.inProgress)
/// StatusBadge(status: OrderStatus.completed)
/// StatusBadge.fromString('pending')
/// ```
class StatusBadge extends StatelessWidget {
  final OrderStatus status;
  final bool showIcon;
  final bool compact;

  const StatusBadge({
    super.key,
    required this.status,
    this.showIcon = true,
    this.compact = false,
  });

  /// Create StatusBadge from status string
  /// Supports: 'pending', 'in_progress', 'inProgress', 'đang giao', etc.
  factory StatusBadge.fromString(String statusString, {bool showIcon = true, bool compact = false}) {
    final normalized = statusString.toLowerCase().trim();
    
    OrderStatus status;
    if (normalized.contains('đã') || normalized.contains('completed') || normalized.contains('delivered')) {
      status = OrderStatus.completed;
    } else if (normalized.contains('đang') || normalized.contains('progress') || normalized.contains('delivering')) {
      status = OrderStatus.inProgress;
    } else {
      status = OrderStatus.pending;
    }
    
    return StatusBadge(status: status, showIcon: showIcon, compact: compact);
  }

  @override
  Widget build(BuildContext context) {
    final config = _getConfig();
    
    return Container(
      height: compact ? 24 : ComponentTokens.badgeHeight,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : ComponentTokens.badgePaddingH,
        vertical: compact ? 2 : ComponentTokens.badgePaddingV,
      ),
      decoration: BoxDecoration(
        color: config.isFilled ? config.color : Colors.transparent,
        borderRadius: BorderRadius.circular(ComponentTokens.badgeRadius),
        border: config.isFilled 
            ? null 
            : Border.all(color: config.color, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(
              config.icon,
              size: compact ? 12 : ComponentTokens.badgeIconSize,
              color: config.isFilled ? AppColors.white : config.color,
            ),
            SizedBox(width: compact ? 4 : 6),
          ],
          Text(
            config.text,
            style: AppTypography.badge.copyWith(
              color: config.isFilled ? AppColors.white : config.color,
              fontSize: compact ? 10 : 11,
            ),
          ),
        ],
      ),
    );
  }

  _BadgeConfig _getConfig() {
    switch (status) {
      case OrderStatus.pending:
        return _BadgeConfig(
          color: OrderStateTokens.pendingColor,
          text: OrderStateTokens.pendingText,
          icon: OrderStateTokens.pendingIcon,
          isFilled: false, // Outline style for pending
        );
      case OrderStatus.inProgress:
        return _BadgeConfig(
          color: OrderStateTokens.inProgressColor,
          text: OrderStateTokens.inProgressText,
          icon: OrderStateTokens.inProgressIcon,
          isFilled: true,
        );
      case OrderStatus.completed:
        return _BadgeConfig(
          color: OrderStateTokens.completedColor,
          text: OrderStateTokens.completedText,
          icon: OrderStateTokens.completedIcon,
          isFilled: true,
        );
    }
  }
}

/// Internal config class for badge styling
class _BadgeConfig {
  final Color color;
  final String text;
  final IconData icon;
  final bool isFilled;

  _BadgeConfig({
    required this.color,
    required this.text,
    required this.icon,
    required this.isFilled,
  });
}

/// TimeBadge - Displays ceremony/presence time prominently
/// 
/// Usage:
/// ```dart
/// TimeBadge(time: '6:15 AM')
/// TimeBadge(time: '9:30', icon: Icons.access_time)
/// ```
class TimeBadge extends StatelessWidget {
  final String time;
  final IconData icon;
  final Color? backgroundColor;
  final Color? textColor;

  const TimeBadge({
    super.key,
    required this.time,
    this.icon = Icons.schedule,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = backgroundColor ?? AppColors.darkBlue.withOpacity(0.1);
    final fgColor = textColor ?? AppColors.darkBlue;
    
    return Container(
      padding: ComponentTokens.timeBadgePadding,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(ComponentTokens.timeBadgeRadius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: ComponentTokens.timeBadgeIconSize,
            color: fgColor,
          ),
          const SizedBox(width: 6),
          Text(
            time,
            style: AppTypography.timeDisplay.copyWith(color: fgColor),
          ),
        ],
      ),
    );
  }
}
