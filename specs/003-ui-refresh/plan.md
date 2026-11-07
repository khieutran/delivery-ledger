# Implementation Plan: Đợt 1 - Màn mở đầu

**Branch**: `003-ui-refresh` | **Spec**: [spec.md](./spec.md)

## Technical Context

Flutter 3.38.10, không thêm gói mới. Thêm font Noto Serif Display (OFL) vào `packages/core`, dùng dáng hẹp qua `fontVariations` cho giống chữ cao mảnh của thiết kế. Hoạt ảnh dùng `AnimationController` và `CustomPainter`, không lặp vô hạn.

## Constitution Check

Đạt các nguyên tắc liên quan: II (test trước), VI (font giấy phép mở, không có thương hiệu), VIII (không thêm gói), IX (theo chuẩn cấu trúc, đã thêm `intro/` và `theme/`). Không đổi backend.

## Cấu trúc

```text
packages/core/lib/src/
├── auth/login_form.dart      # Form tách từ LoginScreen
├── auth/session_gate.dart    # Dùng IntroOverlay thay màn đăng nhập
├── intro/intro_overlay.dart  # Trình tự hoạt ảnh
├── intro/intro_scene.dart    # Nền, chữ, nút, bản quyền
├── intro/bike_painter.dart   # Xe nét đen
└── theme/app_palette.dart    # Màu dùng chung
```

Màn splash cũ của app bỏ đi vì màn mở đầu thay thế.
