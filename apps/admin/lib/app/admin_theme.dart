import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Màu men lam của trang quản lý: xanh lam gốm, nền men ngà, son đỏ cho dấu hủy, vàng thếp cho thanh đơn đang chọn.
class AdminColors {
  AdminColors._();

  static const lam = Color(0xFF1D3F86);
  static const lamDeep = Color(0xFF142C5E);
  static const lamSoft = Color(0xFFE3EAF6);
  static const men = Color(0xFFF6F3EA);
  static const menPaper = Color(0xFFFBF9F3);
  static const ink = Color(0xFF18233B);
  static const muted = Color(0xFF545E72);
  static const line = Color(0xFFC9D2E4);
  static const son = Color(0xFFB3261E);
  static const kim = Color(0xFFE4C46E);
  static const kimLight = Color(0xFFF6E3A8);
  static const kimEdge = Color(0xFF8A6A1F);
}

const adminFont = 'BeVietnamPro';

ThemeData adminTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AdminColors.lam,
    primary: AdminColors.lam,
    onPrimary: Colors.white,
    surface: AdminColors.menPaper,
    onSurface: AdminColors.ink,
    error: AdminColors.son,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(10),
    borderSide: BorderSide(color: color, width: width),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: adminFont,
    colorScheme: scheme,
    scaffoldBackgroundColor: AdminColors.men,
    appBarTheme: AppBarTheme(
      backgroundColor: AdminColors.men,
      foregroundColor: AdminColors.lamDeep,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: brandSerif(fontSize: 30, color: AdminColors.lamDeep),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 44),
        shape: shape,
        textStyle: const TextStyle(fontFamily: adminFont, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 44),
        shape: shape,
        foregroundColor: AdminColors.lam,
        side: const BorderSide(color: AdminColors.lam),
        textStyle: const TextStyle(fontFamily: adminFont, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: AdminColors.lam)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AdminColors.menPaper,
      border: outline(AdminColors.line, 1),
      enabledBorder: outline(AdminColors.line, 1),
      focusedBorder: outline(AdminColors.lam, 1.6),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AdminColors.menPaper,
      selectedColor: AdminColors.lam,
      checkmarkColor: Colors.white,
      side: const BorderSide(color: AdminColors.line),
      labelStyle: WidgetStateTextStyle.resolveWith(
        (states) => TextStyle(
          fontFamily: adminFont,
          color: states.contains(WidgetState.selected) ? Colors.white : AdminColors.ink,
          fontWeight: FontWeight.w500,
        ),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: AdminColors.menPaper,
        selectedBackgroundColor: AdminColors.lam,
        selectedForegroundColor: Colors.white,
        foregroundColor: AdminColors.ink,
        side: const BorderSide(color: AdminColors.line),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      side: const BorderSide(color: AdminColors.lam, width: 1.5),
    ),
    dividerColor: AdminColors.line,
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dialogTheme: DialogThemeData(
      backgroundColor: AdminColors.menPaper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: AdminColors.lam),
      ),
    ),
  );
}
