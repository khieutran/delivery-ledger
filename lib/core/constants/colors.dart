import 'package:flutter/material.dart';

class AppColors {
  AppColors._();
  // PRIMARY COLORS (Blues)

  /// Dark Blue - Used for Header background
  /// Hex: #1565C0 (Material Blue 800)
  static const Color darkBlue = Color(0xFF1565C0);
  
  /// Blue - Used for active buttons, current month
  /// Hex: #2196F3 (Material Blue 500)
  static const Color blue = Color(0xFF2196F3);
  
  /// Light Blue - Used for body background
  /// Hex: #E3F2FD (Material Blue 50)
  static const Color lightBlue = Color(0xFFE3F2FD);
  
  /// Very Light Blue - Used for cards, subtle backgrounds
  /// Hex: #BBDEFB (Material Blue 100)
  static const Color veryLightBlue = Color(0xFFBBDEFB);

  // NEUTRAL COLORS
  
  /// White - Used for text on dark backgrounds
  static const Color white = Color(0xFFFFFFFF);
  
  /// Black - Used for main text
  static const Color black = Color(0xFF000000);
  
  /// Grey - Used for secondary text, borders
  static const Color grey = Color(0xFF9E9E9E);
  
  /// Light Grey - Used for disabled states
  static const Color lightGrey = Color(0xFFE0E0E0);
  
  /// Dark Grey - Used for important secondary text
  static const Color darkGrey = Color(0xFF616161);

  // SEMANTIC COLORS (colors with meaning)
  
  /// Success Green - Used for completed orders, positive income
  static const Color success = Color(0xFF4CAF50);
  
  /// Warning Orange - Used for pending items
  static const Color warning = Color(0xFFFF9800);
  
  /// Error Red - Used for errors, remaining payment
  static const Color error = Color(0xFFF44336);
  
  /// Info Blue - Used for information messages
  static const Color info = Color(0xFF2196F3);

  // INCOME SCREEN SPECIFIC
  
  /// Past Month Color - Dark blue, clickable
  static const Color pastMonth = darkBlue;
  
  /// Current Month Color - Blue, clickable
  static const Color currentMonth = blue;
  
  /// Future Month Color - Light blue, disabled
  static const Color futureMonth = lightGrey;
  
  /// Working Day Circle - Blue circle on calendar
  static const Color workingDay = blue;

  // CARD COLORS
  
  /// Card Background
  static const Color cardBackground = white;
  
  /// Card Shadow
  static const Color cardShadow = Color(0x1A000000); // Black with 10% opacity
}
