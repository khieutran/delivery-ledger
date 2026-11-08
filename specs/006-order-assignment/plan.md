# Implementation Plan: Chia đơn và nhân viên nhận đơn

**Branch**: `006-order-assignment` | **Date**: 2026-11-08 | **Spec**: [spec.md](spec.md)

## Summary

Backend thêm người giữ đơn, hai trạng thái Đã chia và Đã liên hệ, lịch sử đơn, đăng ký thiết bị và dịch vụ thông báo gửi qua FCM (có bộ gửi giả khi máy không có khóa). Trang quản lý chia, chia lại, bỏ chia từ thanh đơn đang chọn, thấy người nhận, số lần chưa gọi được và lịch sử. App nhân viên bỏ dữ liệu đơn cục bộ, lấy đơn được chia từ máy chủ, giữ bản sao để xem khi mất mạng, ghi liên hệ qua hàng đợi chống trùng và nhận thông báo đẩy.

## Technical Context

**Language/Version**: TypeScript 5.9 trên Node 24, Dart 3.10 với Flutter 3.38.10

**Primary Dependencies**: NestJS 12, Prisma 7.10.1, PostgreSQL 18. Thêm `google-auth-library` 11.3.3 cho backend; `firebase_core` 5.1.0, `firebase_messaging` 17.0.1 cho `apps/mobile`. `hive` có sẵn.

**Storage**: PostgreSQL qua migration Prisma; Hive trên app nhân viên

**Testing**: Jest e2e với PostgreSQL thật; `flutter_test` cho core, admin, mobile; kiểm chứng thông báo thật trên máy ảo Android

**Target Platform**: Trang quản lý trên Chrome; app nhân viên Android (iOS chưa kiểm chứng); backend trong Docker

**Project Type**: Monorepo gồm web, mobile, package dùng chung và backend

**Performance Goals**: Chia 200 đơn trong một lần dưới 1 giây phía máy chủ; thông báo tới máy trong 10 giây (SC-002)

**Constraints**: Nhân viên chỉ thấy đơn của mình; liên hệ ghi được khi mất mạng; khóa Firebase không vào git, không vào image Docker

**Scale/Scope**: 1 quản lý, vài nhân viên, dưới 100 đơn mỗi ngày

## Constitution Check

| Nguyên tắc | Kết quả |
|---|---|
| I. Đặc tả trước | Đạt, spec đã chốt hai điểm với chủ dự án |
| II. Test trước | Đạt, mỗi task code có task test đứng trước |
| III. Tiền do server tính | Đạt. Phase này không tính tiền; app nhân viên bỏ phần tính tiền ở máy (FR-018) |
| IV. Phân quyền ở backend | Đạt. Route quản lý `@Roles('ADMIN')`, route nhân viên `@Roles('COURIER')` và lọc theo `assignee_id = người gọi`; đơn của người khác trả 404. Bảng quyền e2e thêm 8 route. Giá bán không trả cho nhân viên |
| V. Chịu được mất mạng | Đạt. Bản sao đơn trong Hive, hàng đợi liên hệ có `clientId`, hiện rõ chưa đồng bộ |
| VI. Trung tính, không lộ bí mật | Đạt. Khóa Firebase ở `backend/secrets/` và `google-services.json` đều bị git bỏ qua; `secrets/` bị loại khỏi image, gắn vào container lúc chạy |
| VII. Riêng tư vị trí | Không liên quan, chưa thu vị trí |
| VIII. Đơn giản, thư viện có lý do | `google-auth-library`: chỉ để đổi khóa service account lấy access token FCM, thay vì `firebase-admin` nặng (research R1). `firebase_core`, `firebase_messaging`: gói chính thức để nhận thông báo (R8). Không thêm hàng đợi riêng (R3) |
| IX. Cấu trúc | Đạt, theo bảng bên dưới; xóa phần đóng băng bị thay (R9) |

## Project Structure

### Documentation (this feature)

```text
specs/006-order-assignment/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/api.md
├── checklists/requirements.md
└── tasks.md                      # Bước tasks tạo
```

### Source Code

```text
backend/
├── prisma/migrations/<timestamp>_order_assignment/
├── secrets/                      # Không vào git, không vào image; gắn vào container khi chạy
├── docker-compose.yml            # Gắn ./secrets chỉ đọc, thêm PUSH_DRIVER, FIREBASE_CREDENTIALS_FILE
├── src/config/                   # Đọc PUSH_DRIVER, FIREBASE_CREDENTIALS_FILE
├── src/orders/
│   ├── dto/assign-input.dto.ts, order-event.dto.ts
│   ├── assignment.service.ts     # Chia, chia lại, bỏ chia, danh sách người nhận
│   ├── order-events.ts           # Ghi lịch sử trong transaction
│   └── orders.service.ts         # Lọc assignee, mở sửa cho ASSIGNED/CONTACTED, báo khi đổi thông tin hoặc hủy
├── src/courier-orders/           # Route /me/orders cho nhân viên
│   ├── dto/
│   ├── courier-orders.module.ts, .controller.ts, .service.ts
├── src/notifications/            # Bảng notifications, gửi nền, bộ gửi FCM và bộ gửi giả
│   ├── notifications.module.ts, notifications.service.ts
│   ├── fcm.sender.ts, fake.sender.ts, push-sender.ts
│   └── messages.ts               # Tiêu đề, nội dung từng loại thông báo
├── src/devices/                  # /me/devices; xóa thiết bị khi thu hồi phiên
└── test/                         # assignment, courier-orders, contacts, devices, notifications e2e; bảng quyền

apps/admin/lib/features/orders/
├── data/                         # assignment_repository; OrderSummary thêm assignee, failedContactCount
└── presentation/
    ├── widgets/assign_dialog.dart, order_history.dart
    ├── widgets/orders_filter_bar.dart   # Lọc nhân viên, "Chưa chia", trạng thái mới
    ├── widgets/orders_table.dart        # Cột người nhận, con dấu Chia/Gọi, số lần chưa gọi
    └── screens/orders_page.dart, order_form_page.dart

apps/mobile/lib/
├── app/home_shell.dart           # Còn hai tab: Đơn và Khác
├── features/assigned_orders/
│   ├── data/                     # courier_orders_repository (API + Hive), contact_queue
│   └── presentation/{screens,widgets,controllers}/
├── features/push/                # Khởi tạo Firebase, đăng ký token, mở màn từ thông báo
└── (xóa) features/orders, features/income, data/, core/utils/fee_calculator.dart
apps/mobile/test/features/{assigned_orders,push}/
```

**Structure Decision**:
- Route của nhân viên tách thành module `courier-orders` vì khác người dùng, khác quyền và khác hình dạng dữ liệu so với `orders` của quản lý. Hai module dùng chung bảng qua Prisma, không gọi chéo service.
- Thông báo là module riêng, `orders` và `courier-orders` không phụ thuộc lẫn nhau. `orders` gọi `NotificationsService.enqueue()` trong transaction; module này `exports` đúng service đó.
- Gói `packages/core` không đổi: mọi phần mới chỉ một ứng dụng dùng (chuẩn cấu trúc mục 5). `LunarDate` đã có sẵn trong core.

## Phân công

| Phần | Người làm | Lý do |
|---|---|---|
| Backend (migration, chia đơn, lịch sử, thông báo, thiết bị, route nhân viên, bảng quyền) | Claude | Cần Docker và PostgreSQL thật cho test e2e |
| Trang quản lý | Claude | Nối trực tiếp với backend, kiểm chứng trên Chrome |
| App nhân viên (danh sách, chi tiết, gọi khách, hàng đợi liên hệ, bản sao Hive, nhận thông báo, xóa code cục bộ) | Codex | Độc lập với hai phần trên, chỉ cần hợp đồng `contracts/api.md`; test bằng `flutter test` với API giả |
| Ghép nối, máy ảo Android, thông báo thật, `make check` | Claude | Cần máy ảo và khóa Firebase trên máy |

Codex làm trong worktree riêng, nhận prompt kèm spec, plan, hợp đồng API và danh sách task của mình; Claude rà lại code, chạy test và gộp vào nhánh phase.

## Complexity Tracking

| Điểm | Lý do |
|---|---|
| Bảng `notifications` thay vì gửi rồi quên | Cần để test e2e đọc được ai nhận gì, để gửi lại sau khi máy chủ khởi động lại, và để tra cứu khi nhân viên báo không nhận được |
| Xóa chức năng cục bộ thay vì chỉ ẩn | Chuẩn cấu trúc không cho để code chết; Phase 5, 6 viết lại trên máy chủ, lịch sử git vẫn giữ bản cũ |
