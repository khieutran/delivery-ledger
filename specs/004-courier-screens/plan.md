# Implementation Plan: Làm mới các màn app nhân viên

**Branch**: `004-courier-screens` | **Date**: 2026-11-07 | **Spec**: [spec.md](spec.md)

## Summary

Làm lại toàn bộ màn sau đăng nhập của app nhân viên theo gu của chủ dự án, cùng họ với màn mở đầu đã duyệt. Logic, repository và quy tắc tính tiền giữ nguyên. Các màn cũ trong `apps/mobile/lib/presentation/` được thay bằng `features/` và xóa, nên phần đó hết đóng băng.

## Technical Context

**Language/Version**: Dart 3.10, Flutter 3.38.10

**Primary Dependencies**: provider, hive, table_calendar, `so_giao_hang_core`

**Storage**: Hive trên máy, không đổi schema

**Testing**: flutter_test, Hive thật trong thư mục tạm cho test luồng

**Target Platform**: Android, iOS chưa build được vì chưa có Xcode

**Project Type**: Ứng dụng di động trong monorepo

**Performance Goals**: Cuộn và chuyển tab mượt trên máy ảo Pixel_6

**Constraints**: Màn 320 điểm, chữ 1,5 lần, vùng bấm 44 điểm, tương phản 4,5:1

**Scale/Scope**: 7 màn: danh sách, chi tiết, sửa đơn, thêm đơn, thu nhập, Khác, khung ba tab

## Constitution Check

| Nguyên tắc | Kết quả |
|---|---|
| I. Đặc tả trước | Đạt, có spec, plan, tasks trước khi code |
| II. Test trước | Đạt, mỗi màn viết test trước |
| III. Tiền do server tính | Ngoại lệ có sẵn: đơn chưa có backend, vẫn dùng `FeeCalculator`. Đợt này không đổi quy tắc, Phase 6 chuyển lên server |
| IV. Phân quyền ở backend | Không liên quan, không đổi API |
| V. Chịu được mất mạng | Đạt, đơn vẫn lưu trên máy |
| VI. Trung tính thương hiệu | Đạt, không thêm tên, logo, dữ liệu khách |
| VII. Riêng tư vị trí | Không liên quan |
| VIII. Đơn giản, lát dọc | Đạt, giữ viewmodel, làm từng màn chạy được |
| IX. Cấu trúc nhất quán | Đạt, chuyển vào `features/`, cập nhật chuẩn lên bản 1.3 |

## Project Structure

```text
apps/mobile/lib/
├── main.dart
├── app/
│   ├── app_theme.dart            # ThemeData và màu trạng thái, dựa trên AppPalette
│   └── home_shell.dart           # Ba tab Giao Hàng, Thu Nhập, Khác
├── features/
│   ├── orders/presentation/
│   │   ├── controllers/delivery_viewmodel.dart
│   │   ├── screens/              # order_list_page, order_detail_page, add_order_page
│   │   └── widgets/              # order_card, day_header, shift_bar, photo_slots,
│   │                             # pricing_card, order_form, order_preview
│   ├── income/presentation/
│   │   ├── controllers/income_viewmodel.dart
│   │   ├── screens/income_page.dart
│   │   └── widgets/              # month_selector, month_summary, income_calendar, day_income
│   └── more/presentation/screens/more_page.dart
├── shared/
│   ├── base_viewmodel.dart
│   └── widgets/                  # gradient_header, state_view
├── core/utils/                   # Giữ: fee_calculator, phone_launcher, text_parser
└── data/                         # Giữ nguyên tới khi Phase 2 thay
```

Xóa `apps/mobile/lib/presentation/`, `core/theme/`, và phần `core/constants/` không còn ai dùng.

**Structure Decision**: Viewmodel chuyển chỗ, không đổi logic. Tính năng được import `lib/data/` và `lib/core/utils/` tới khi Phase 2 thay, ghi vào mục 9 của chuẩn cấu trúc.

## Complexity Tracking

Không có vi phạm cần giải trình.
