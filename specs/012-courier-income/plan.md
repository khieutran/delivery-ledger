# Implementation Plan: Tab Thu nhập và tab Giao hàng của app nhân viên

**Branch**: `012-courier-income` | **Date**: 2026-11-13 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/012-courier-income/spec.md`; bản mẫu đã duyệt `specs/012-courier-income/mock/thu-nhap.html`.

## Summary

Hiện lại tab giữa **Thu nhập** của app nhân viên, gồm hai tab con: **Ngày** (ca đang mở với ba số và nút Chốt ca, đơn hoàn thành của ngày kèm công, ca đã chốt trong ngày, lùi/tiến ngày) và **Tháng** (theo thiết kế Thu Nhập Phase 004: tổng tháng, hàng chọn tháng, thẻ số liệu, lịch tháng tô ngày đã chốt ca, ô chờ chốt ca, danh sách ca). Chỉ đơn đã vào ca đã chốt mới tính vào tháng. Máy chủ thêm hai API đọc `GET /me/income/day` và `GET /me/income/month` cộng từ `order_wages` và `shifts` của Phase 6 (không đổi dữ liệu). Tab Đang giao đổi tên **Giao hàng**, chia hai mục mở/đóng Đang giao / Đã giao; Chốt ca chỉ còn ở tab Thu nhập (bỏ nút trên tab Giao hàng, mục Ca làm ở tab Khác và màn Ca làm riêng). Quyết định chi tiết ở [research.md](./research.md).

## Technical Context

**Language/Version**: Dart 3 / Flutter 3.38.10 (app nhân viên); TypeScript, NestJS, Prisma 7.10 (backend)

**Primary Dependencies**: Hive (bản lưu), `so_giao_hang_core` (ApiClient, màu, chữ serif, lịch âm); không thêm thư viện mới

**Storage**: PostgreSQL (đọc `order_wages`, `shifts`, `order_completions`, `orders`; không migration); Hive box mới `income_cache`

**Testing**: Jest e2e (backend), `flutter test` (app); máy ảo Android theo quickstart

**Target Platform**: Android (app nhân viên), máy chủ Docker

**Project Type**: mobile-app + API

**Performance Goals**: hai API đọc trả về dưới 300 ms với một tháng ~100 đơn; tab Thu nhập mở từ bản lưu ngay, tải mạng sau

**Constraints**: tiền do máy chủ cộng (nguyên tắc III); chịu mất mạng (V); ngày giờ theo giờ Việt Nam, test chạy được với `TZ=UTC`

**Scale/Scope**: 1–vài nhân viên, ~5–20 đơn/ngày; 3 màn đổi (HomeShell, tab Giao hàng, tab Khác), 1 màn mới (Thu nhập với hai tab con)

## Constitution Check

| Nguyên tắc | Đánh giá |
|---|---|
| I. Đặc tả trước | Spec đã duyệt, bản mẫu đã duyệt; tasks → analyze → chờ duyệt mới code. Đạt |
| II. Test trước | tasks đặt test (e2e API, test JSON thật, widget) trước code; thấy đỏ trước. Đạt |
| III. Tiền do server tính | Tổng ngày/tháng, phần chờ chốt ca cộng ở máy chủ; app chỉ hiển thị. Ba số ca đang mở dùng API Phase 6. Đạt |
| IV. Phân quyền ở backend | Hai route `@Roles('COURIER')`, lọc theo người đăng nhập; e2e nhân viên khác không thấy, quản lý 403; bảng phân quyền. Đạt |
| V. Chịu được mất mạng | Bản lưu `income_cache`, báo "Chưa có mạng"; hoàn thành đơn khi mất mạng chuyển mục ngay (Phase 6 queue). Đạt |
| VI. Trung tính, không bí mật | Không tên công ty, dữ liệu giả. Đạt |
| VII. Riêng tư vị trí | Không thu vị trí mới. Không áp dụng |
| VIII. Đơn giản, lát dọc | Không thêm thư viện (lịch tự vẽ); một lát dọc API → app. Đạt |
| IX. Cấu trúc nhất quán | File mới theo `docs/structure-standard.md` (bên dưới); xóa `ShiftScreen` và đường vào cũ cùng commit. Đạt |

Không có vi phạm cần ghi ở Complexity Tracking.

## Project Structure

### Documentation (this feature)

```text
specs/012-courier-income/
├── spec.md
├── plan.md              # file này
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── api.md
│   └── ui.md
├── mock/thu-nhap.html   # bản mẫu đã duyệt
├── checklists/requirements.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
backend/src/earnings/
├── income.service.ts            # MỚI: cộng ngày, tháng từ order_wages + shifts
├── income.controller.ts         # MỚI: GET /me/income/day, /me/income/month (COURIER)
├── dto/income.dto.ts            # MỚI: đọc tham số day/month, dạng trả về
└── earnings.module.ts           # SỬA: đăng ký controller, service
backend/test/
├── income.e2e-spec.ts           # MỚI
└── permission-matrix.e2e-spec.ts# SỬA: hai route mới

apps/mobile/lib/
├── app/home_shell.dart          # SỬA: ba tab, tab-income
├── main.dart                    # SỬA: mở box income_cache, nối IncomeController
├── features/income/             # MỚI
│   ├── data/
│   │   ├── income_models.dart       # IncomeDay, IncomeMonth, … (fromJson)
│   │   ├── income_repository.dart   # gọi hai API
│   │   └── income_cache.dart        # bản lưu Hive (ngày, tháng, ca đang mở)
│   └── presentation/
│       ├── controllers/income_controller.dart
│       ├── screens/income_screen.dart  # hai tab con
│       └── widgets/
│           ├── day_view.dart
│           ├── open_shift_card.dart    # khối Ca đang mở + Chốt ca (dùng ShiftController)
│           ├── month_view.dart
│           └── month_calendar.dart
├── features/shift/
│   ├── data/shift_repository.dart                       # giữ
│   ├── presentation/controllers/shift_controller.dart   # SỬA: dùng bản lưu ca đang mở khi mất mạng
│   └── presentation/screens/shift_screen.dart           # XÓA
├── features/assigned_orders/presentation/screens/
│   ├── assigned_orders_screen.dart  # SỬA: nhãn tab "Giao hàng", bỏ onOpenShift
│   └── today_view.dart              # SỬA: hai mục mở/đóng, bỏ shift-open
└── features/more/presentation/screens/more_page.dart  # SỬA: bỏ mục Ca làm

apps/mobile/test/
├── features/income/…            # MỚI: models (JSON thật), cache, controller, màn Ngày/Tháng, lịch
├── features/assigned_orders/…   # SỬA: hai mục, không còn shift-open
├── features/shift/…             # SỬA: bỏ test ShiftScreen, giữ test controller
├── features/more/…              # SỬA
└── app/home_shell_test.dart     # SỬA: ba tab
```

**Structure Decision**: Mobile + API theo `docs/structure-standard.md`: tính năng mới `features/income` (data / presentation), API thu nhập thuộc module `earnings` có sẵn (cùng công, ca). Không có thư mục cấp gốc mới.

## Complexity Tracking

Không có.
