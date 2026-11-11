# Implementation Plan: Màn Giao Hàng mới của app nhân viên

**Branch**: `009-courier-home` | **Date**: 2026-11-11 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/009-courier-home/spec.md`; bản mẫu đã duyệt `mock/dang-giao.html`.

## Summary

Làm lại màn Giao Hàng của app nhân viên: tab Đang giao (hôm nay) bên trái và mở mặc định, tab Chờ liên hệ bên phải; số trên đầu theo tab; thẻ giao ba tầng theo màu trạng thái, chớp vàng hoặc đỏ khi gần trễ hoặc trễ kèm số phút; bấm thẻ mở chi tiết; giữ lâu kéo để đổi thứ tự; kéo xuống để làm mới và tự tải lại; chốt tuyến chuyển sang ô Tuyến ngày mai ở tab Chờ liên hệ với màn Xem tuyến. Chỉ sửa `apps/mobile`. Dùng lại API tuyến và chốt của Phase 4 (đổi thứ tự trong ngày gửi qua `POST /me/route/confirm`), chạy đơn của Phase 5; không đổi backend (research R6, R7).

## Technical Context

**Language/Version**: Dart 3.10, Flutter 3.38.10

**Primary Dependencies**: Có sẵn: Hive, url_launcher, geolocator, image_picker, flutter_local_notifications, `so_giao_hang_core`. Không thêm thư viện (R5).

**Storage**: Hive trên máy: thêm khóa thứ tự chờ gửi theo ngày trong box tuyến hiện có (`data-model.md`).

**Testing**: `flutter_test` (unit, widget). Hive và hàng chờ chạy bất đồng bộ thật nên dùng `settle()` như Phase 5. Đồng hồ và hẹn giờ nhận qua tham số để test.

**Target Platform**: Android (máy ảo API 36 và máy thật của chủ dự án).

**Project Type**: Mobile app trong monorepo.

**Performance Goals**: Danh sách 20 thẻ cuộn mượt khi 5 thẻ cùng chớp (một `AnimationController` mỗi thẻ cảnh báo, chỉ dựng lại nền); dựng lại theo phút, không theo giây.

**Constraints**: Chạy được khi mất mạng (nguyên tắc V); vùng bấm ≥ 44 điểm; màn 320 điểm chữ 1,5 lần không tràn; chớp ≤ 3 lần mỗi giây, tắt khi giảm chuyển động.

**Scale/Scope**: Một màn chính hai tab, một màn Xem tuyến, chi tiết đơn; khoảng 5–20 đơn mỗi ngày mỗi nhân viên.

## Constitution Check

| Nguyên tắc | Kết quả |
|---|---|
| I. Đặc tả trước | Đạt. Bản mẫu và spec chủ dự án duyệt 2026-11-11 |
| II. Test trước | Đạt, mỗi task code có task test đứng trước |
| III. Tiền do server tính | Không liên quan, phase này không có tiền |
| IV. Phân quyền ở backend | Không đổi backend; app chỉ gọi `/me/*` sẵn có với quyền COURIER |
| V. Chịu được mất mạng | Đạt. Đổi thứ tự lưu trên máy và gửi lại khi có mạng (R6); bản lưu kèm giờ; tự thử lại mỗi 10 giây khi mất mạng (R5) |
| VI. Trung tính, không lộ bí mật | Đạt. Dữ liệu trong bản mẫu và test là giả |
| VII. Riêng tư vị trí | Không đổi: ghi vị trí vẫn chỉ khi có lượt chạy |
| VIII. Đơn giản | Đạt. Không thêm thư viện; dùng `ReorderableListView`, `RefreshIndicator`, `AnimationController` có sẵn |
| IX. Cấu trúc | Đạt, mọi file nằm trong tính năng `assigned_orders`, theo bảng dưới |

## Project Structure

### Documentation (this feature)

```text
specs/009-courier-home/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/ui.md        # hành vi màn hình và API dùng lại
├── mock/                  # bản mẫu đã duyệt và ảnh
├── checklists/requirements.md
└── tasks.md               # do /speckit-tasks tạo
```

### Source Code (repository root)

```text
apps/mobile/lib/features/assigned_orders/
├── data/
│   ├── late_level.dart              # MỚI: lateLevel() thuần (R3)
│   └── route_repository.dart        # SỬA: thứ tự chờ gửi theo ngày, gửi lại khi có mạng (R6)
├── presentation/
│   ├── controllers/
│   │   ├── assigned_orders_controller.dart  # SỬA: tải tuyến hôm nay và các ngày tới, số trên đầu, tự tải lại (R5, R7, R8)
│   │   ├── minute_ticker.dart       # MỚI: báo mỗi đầu phút (R3)
│   │   └── auto_refresh.dart        # MỚI: tự tải lại 2 phút, 10 giây khi mất mạng, dừng khi ở nền (R5)
│   ├── screens/
│   │   ├── assigned_orders_screen.dart      # SỬA: hai tab mới, số theo tab, kéo để làm mới, bỏ nút làm mới và thanh đáy
│   │   ├── today_view.dart          # MỚI: tab Đang giao
│   │   ├── route_view.dart          # SỬA: thành màn Xem tuyến một ngày tới (R9)
│   │   └── assigned_order_detail_screen.dart # SỬA: thao tác chạy đơn, Đưa lên trước/xuống sau
│   └── widgets/
│       ├── delivery_card.dart       # MỚI: thẻ ba tầng
│       ├── flashing_card.dart       # MỚI: nền chớp và dải cảnh báo (R2)
│       ├── upcoming_routes.dart     # MỚI: ô Tuyến ngày mai và các ngày sau
│       ├── orders_header.dart       # SỬA: ba số theo tab
│       └── run_actions.dart         # SỬA: tách nút chính để thẻ và chi tiết dùng chung
apps/mobile/lib/app/app_theme.dart   # SỬA: màu cảnh báo, nhãn đã giao
apps/mobile/test/features/assigned_orders/...  # test tương ứng từng file trên
```

**Structure Decision**: Giữ tính năng `assigned_orders` theo chuẩn cấu trúc 1.7. `route_view.dart` giữ tên file để lịch sử git dễ theo dõi; lớp đổi vai thành màn Xem tuyến. Không đụng `apps/admin`, `backend`, `packages/core`.

## Complexity Tracking

Không có vi phạm cần biện minh.
