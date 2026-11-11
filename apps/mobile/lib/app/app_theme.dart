import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Màu nghiệp vụ của app nhân viên, lấy ý từ thiết kế của chủ dự án.
class CourierColors {
  CourierColors._();

  static const background = Color(0xFFF0F7FC);
  static const start = Color(0xFF2E7D32);
  static const end = Color(0xFFC62828);
  static const complete = Color(0xFFB85600);
  static const money = Color(0xFF1E7E34);
  static const deposit = Color(0xFFB85600);
  static const note = Color(0xFFC62828);
  static const noteSurface = Color(0xFFFDECEA);
  static const line = Color(0xFFD5E3EE);

  /// Nhãn "Đã giao" trên thẻ xanh đậm.
  static const doneTag = Color(0xFFE3F6E5);
  static const doneTagText = Color(0xFF1B5E20);
}

/// Nền chớp của thẻ gần trễ (vàng) và trễ (đỏ), chữ trên thẻ dùng màu mực (research R2).
enum WarningColors {
  soon(Color(0xFFFFF6D6), Color(0xFFFFD54F), Color(0xFFFFE58A), Color(0xFF3D2600), Color(0xFFFFD54F)),
  late(Color(0xFFFFE3E0), Color(0xFFF28B82), Color(0xFFF7B4AE), Color(0xFFB71C1C), Colors.white);

  const WarningColors(this.from, this.to, this.still, this.banner, this.bannerText);

  /// Hai đầu nhịp chớp.
  final Color from, to;

  /// Màu đứng yên khi máy bật giảm chuyển động.
  final Color still;

  /// Dải trên đầu thẻ.
  final Color banner, bannerText;
}

/// Màu thẻ theo trạng thái đơn. Luôn đi kèm nhãn chữ.
enum OrderStatusStyle {
  done(Color(0xFF1B5A85), Colors.white),
  shipping(Color(0xFF1F78B8), Colors.white),
  pending(Color(0xFFD6EAF8), AppPalette.ink),
  cancelled(Color(0xFFE6EBEF), AppPalette.muted);

  const OrderStatusStyle(this.background, this.foreground);

  final Color background;
  final Color foreground;
}

class AppTheme {
  AppTheme._();

  static const _radius = 14.0;
  static const _buttonSize = Size(64, 52);

  static OutlineInputBorder _outline(Color color, double width) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(_radius),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static final _buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(_radius));

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.primary,
      primary: AppPalette.primary,
      error: CourierColors.end,
      surface: AppPalette.surface,
      onSurface: AppPalette.ink,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: CourierColors.background,
      dividerColor: CourierColors.line,
      appBarTheme: AppBarTheme(
        backgroundColor: AppPalette.skyBottom,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: brandSerif(fontSize: 26, color: Colors.white),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: _buttonSize,
          shape: _buttonShape,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: _buttonSize,
          shape: _buttonShape,
          foregroundColor: AppPalette.primary,
          side: const BorderSide(color: AppPalette.border),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: _buttonSize,
          shape: _buttonShape,
          backgroundColor: AppPalette.primary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppPalette.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: _outline(AppPalette.border, 1),
        enabledBorder: _outline(AppPalette.border, 1),
        focusedBorder: _outline(AppPalette.primary, 2),
        errorBorder: _outline(CourierColors.end, 1),
        focusedErrorBorder: _outline(CourierColors.end, 2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppPalette.surface,
        indicatorColor: OrderStatusStyle.pending.background,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? AppPalette.skyBottom : AppPalette.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? AppPalette.skyBottom : AppPalette.muted);
        }),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppPalette.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
