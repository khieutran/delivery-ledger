import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Màu và kiểu nút, ô nhập của trang quản lý, cùng tông xanh với màn đăng nhập.
ThemeData adminTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppPalette.primary,
    primary: AppPalette.primary,
    surface: AppPalette.surface,
    onSurface: AppPalette.ink,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: width),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: const Color(0xFFF4F8FD),
    appBarTheme: AppBarTheme(
      backgroundColor: AppPalette.surface,
      foregroundColor: AppPalette.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: brandSerif(fontSize: 28, color: AppPalette.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(44, 44), shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 44),
        shape: shape,
        side: const BorderSide(color: AppPalette.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppPalette.surface,
      border: outline(AppPalette.border, 1),
      enabledBorder: outline(AppPalette.border, 1),
      focusedBorder: outline(AppPalette.primary, 2),
    ),
    chipTheme: ChipThemeData(
      selectedColor: const Color(0xFFD6EAF8),
      checkmarkColor: AppPalette.skyBottom,
      side: const BorderSide(color: Color(0xFFC9D8E6)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: const Color(0xFFD6EAF8),
        selectedForegroundColor: AppPalette.skyBottom,
      ),
    ),
    checkboxTheme: CheckboxThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4))),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
  );
}
