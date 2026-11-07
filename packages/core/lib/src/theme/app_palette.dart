import 'package:flutter/material.dart';

/// Màu dùng chung của sản phẩm, rút từ thiết kế của chủ dự án.
class AppPalette {
  AppPalette._();

  static const skyTop = Color(0xFF2E9CE8);
  static const skyBottom = Color(0xFF1B5A85);
  static const primary = Color(0xFF1565C0);
  static const primaryPressed = Color(0xFF3F7CC7);
  static const ink = Color(0xFF10253F);
  static const muted = Color(0xFF4F6275);
  static const border = Color(0xFF7B8FA1);
  static const surface = Colors.white;
  static const paperEdge = Color(0xFFF2F7FB);
  static const tearShadow = Color(0x33061B2E);
  static const errorText = Color(0xFFB3261E);
  static const errorSurface = Color(0xFFFDECEA);
  static const noticeText = Color(0xFF7A4300);
  static const noticeSurface = Color(0xFFFFF3E0);

  static const skyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0, 0.72],
    colors: [skyTop, skyBottom],
  );
}

/// Chữ serif cao mảnh của thương hiệu.
TextStyle brandSerif({required double fontSize, required Color color, double height = 1.1}) {
  return TextStyle(
    fontFamily: 'NotoSerifDisplay',
    package: 'so_giao_hang_core',
    fontVariations: const [FontVariation('wdth', 62.5), FontVariation('wght', 400)],
    fontSize: fontSize,
    height: height,
    color: color,
  );
}
