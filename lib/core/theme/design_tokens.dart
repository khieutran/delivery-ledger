// =============================================================================
// FILE: design_tokens.dart
// PURPOSE: Unified design system tokens for consistent UI
// =============================================================================
//
// This file extends colors.dart and dimensions.dart with:
// - Semantic color mappings for order states
// - Typography styles
// - Component-specific tokens
// =============================================================================

import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/dimensions.dart';

/// Design tokens for order/delivery states
class OrderStateTokens {
  OrderStateTokens._();

  // ===================
  // STATUS COLORS
  // ===================
  
  /// Chờ Giao - Waiting to deliver
  static const Color pendingColor = AppColors.grey;
  static const Color pendingBackground = Color(0xFFF5F5F5);
  
  /// Đang Giao - In progress
  static const Color inProgressColor = AppColors.warning;
  static const Color inProgressBackground = Color(0xFFFFF3E0);
  
  /// Đã Giao - Completed
  static const Color completedColor = AppColors.success;
  static const Color completedBackground = Color(0xFFE8F5E9);

  // ===================
  // STATUS TEXT
  // ===================
  
  static const String pendingText = 'Chờ Giao';
  static const String inProgressText = 'Đang Giao';
  static const String completedText = 'Đã Giao';

  // ===================
  // STATUS ICONS
  // ===================
  
  static const IconData pendingIcon = Icons.schedule;
  static const IconData inProgressIcon = Icons.local_shipping;
  static const IconData completedIcon = Icons.check_circle;
}

/// Typography styles following Material Design 3
class AppTypography {
  AppTypography._();

  // ===================
  // HEADINGS
  // ===================
  
  /// H1 - Screen titles (24sp Bold)
  static const TextStyle h1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    height: 1.33, // 32sp line height
    color: AppColors.black,
  );
  
  /// H2 - Section headers (20sp SemiBold)
  static const TextStyle h2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.4, // 28sp line height
    color: AppColors.black,
  );
  
  /// H3 - Card titles, emphasis (16sp SemiBold)
  static const TextStyle h3 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.5, // 24sp line height
    color: AppColors.black,
  );

  // ===================
  // BODY TEXT
  // ===================
  
  /// Body1 - Main content (16sp Regular)
  static const TextStyle body1 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    height: 1.5, // 24sp line height
    color: AppColors.black,
  );
  
  /// Body2 - Secondary content (14sp Regular)
  static const TextStyle body2 = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    height: 1.43, // 20sp line height
    color: AppColors.darkGrey,
  );

  // ===================
  // SPECIAL STYLES
  // ===================
  
  /// Caption - Labels, hints (12sp Regular)
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    height: 1.33, // 16sp line height
    color: AppColors.grey,
  );
  
  /// Button text (14sp SemiBold)
  static const TextStyle button = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.43, // 20sp line height
    letterSpacing: 0.5,
  );
  
  /// Badge text (11sp SemiBold)
  static const TextStyle badge = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 1.45, // 16sp line height
  );
  
  /// Time display - Large emphasis (18sp Bold)
  static const TextStyle timeDisplay = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.bold,
    height: 1.33,
    color: AppColors.darkBlue,
  );
  
  /// Price display (16sp Bold)
  static const TextStyle price = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    height: 1.5,
    color: AppColors.darkBlue,
  );
  
  /// Price total - Large emphasis (20sp Bold)
  static const TextStyle priceTotal = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    height: 1.4,
    color: AppColors.success,
  );
}

/// Component-specific design tokens
class ComponentTokens {
  ComponentTokens._();

  // ===================
  // ORDER CARD
  // ===================
  
  /// Card left stripe width
  static const double cardStripeWidth = 4.0;
  
  /// Card padding
  static const EdgeInsets cardPadding = EdgeInsets.all(16.0);
  
  /// Card border radius
  static const double cardRadius = 12.0;
  
  /// Card elevation
  static const double cardElevation = 2.0;
  
  /// Space between cards
  static const double cardSpacing = 12.0;

  // ===================
  // STATUS BADGE
  // ===================
  
  /// Badge height
  static const double badgeHeight = 28.0;
  
  /// Badge horizontal padding
  static const double badgePaddingH = 12.0;
  
  /// Badge vertical padding
  static const double badgePaddingV = 4.0;
  
  /// Badge border radius (pill shape)
  static const double badgeRadius = 14.0;
  
  /// Badge icon size
  static const double badgeIconSize = 14.0;

  // ===================
  // TIME BADGE
  // ===================
  
  /// Time badge padding
  static const EdgeInsets timeBadgePadding = EdgeInsets.symmetric(
    horizontal: 10.0,
    vertical: 6.0,
  );
  
  /// Time badge border radius
  static const double timeBadgeRadius = 8.0;
  
  /// Time badge icon size
  static const double timeBadgeIconSize = 16.0;

  // ===================
  // SECTION CARD
  // ===================
  
  /// Section header height
  static const double sectionHeaderHeight = 44.0;
  
  /// Section header padding
  static const EdgeInsets sectionHeaderPadding = EdgeInsets.symmetric(
    horizontal: 16.0,
    vertical: 10.0,
  );
  
  /// Section content padding
  static const EdgeInsets sectionContentPadding = EdgeInsets.all(16.0);
  
  /// Section icon size
  static const double sectionIconSize = 20.0;

  // ===================
  // INFO ROW
  // ===================
  
  /// Label width (fixed)
  static const double infoLabelWidth = 100.0;
  
  /// Row vertical padding
  static const double infoRowPaddingV = 8.0;

  // ===================
  // IMAGE SLOT
  // ===================
  
  /// Image slot size (square)
  static const double imageSlotSize = 100.0;
  
  /// Image slot border width
  static const double imageSlotBorderWidth = 2.0;
  
  /// Image slot border radius
  static const double imageSlotRadius = 12.0;

  // ===================
  // BUTTONS
  // ===================
  
  /// Primary button height
  static const double primaryButtonHeight = 48.0;
  
  /// Secondary button height
  static const double secondaryButtonHeight = 40.0;
  
  /// Button border radius (pill)
  static const double buttonRadius = 24.0;
  
  /// Button min width
  static const double buttonMinWidth = 120.0;

  // ===================
  // PROGRESS BAR
  // ===================
  
  /// Progress bar height
  static const double progressBarHeight = 4.0;
  
  /// Progress step circle size
  static const double progressStepSize = 24.0;
}

/// Utility extension for easy color manipulation
extension ColorExtensions on Color {
  /// Returns color with specified opacity (0.0 - 1.0)
  Color withOpacityValue(double opacity) {
    return Color.fromRGBO(red, green, blue, opacity);
  }
  
  /// Returns a lighter version of the color
  Color lighter([double amount = 0.1]) {
    final hsl = HSLColor.fromColor(this);
    return hsl.withLightness((hsl.lightness + amount).clamp(0.0, 1.0)).toColor();
  }
  
  /// Returns a darker version of the color
  Color darker([double amount = 0.1]) {
    final hsl = HSLColor.fromColor(this);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }
}
