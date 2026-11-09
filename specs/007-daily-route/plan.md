# Implementation Plan: Tuyến giao trong ngày và chỉ đường từng chặng

**Branch**: `007-daily-route` | **Date**: 2026-11-09 | **Spec**: [spec.md](spec.md)

## Summary

Backend thêm cài đặt công ty (một dòng) và bảng tuyến đã chốt; tuyến khi đọc được tính từ đơn đang giữ trong ngày và thứ tự đã chốt, kèm trạng thái Chưa chốt, Đã chốt, Cần chốt lại. Hàm tính chặng và cảnh báo sát giờ nằm trong `packages/core` để hai ứng dụng dùng chung. App nhân viên biến mục Theo ngày thành tuyến: kéo đổi thứ tự, Chốt tuyến, Chỉ đường từng chặng và Xem cả tuyến bằng cách mở Google Maps với địa chỉ điền sẵn. Trang quản lý thêm mục Cài đặt và màn xem tuyến của nhân viên. Sửa luôn lỗi test backend treo khi mở kết nối DB test.

## Technical Context

**Language/Version**: TypeScript 5.9 trên Node 24, Dart 3.10 với Flutter 3.38.10

**Primary Dependencies**: NestJS 12, Prisma 7.10.1, PostgreSQL 18; Flutter. Không thêm thư viện: `url_launcher` có sẵn ở app nhân viên, kéo đổi thứ tự dùng `ReorderableListView` của Flutter.

**Storage**: PostgreSQL qua migration; Hive (bản sao tuyến) trên app nhân viên

**Testing**: Jest e2e với PostgreSQL thật; `flutter_test` cho core, admin, mobile; chạy thật trên máy ảo Android có Google Maps

**Target Platform**: Trang quản lý trên Chrome; app nhân viên Android

**Project Type**: Monorepo gồm web, mobile, package dùng chung và backend

**Performance Goals**: Đọc tuyến một ngày dưới 300 ms phía máy chủ; tính lại cảnh báo khi kéo đổi thứ tự tức thì

**Constraints**: Không gọi dịch vụ bản đồ trả phí; không thu vị trí nhân viên; nhân viên chỉ thấy tuyến của mình

**Scale/Scope**: Vài nhân viên, mỗi người dưới 15 đơn một ngày

## Constitution Check

| Nguyên tắc | Kết quả |
|---|---|
| I. Đặc tả trước | Đạt, ba điểm đã chốt với chủ dự án |
| II. Test trước | Đạt, mỗi task code có task test đứng trước |
| III. Tiền do server tính | Không liên quan, phase này không có tiền |
| IV. Phân quyền ở backend | Đạt. `/settings`, `/routes` `@Roles('ADMIN')`; `/me/route*` `@Roles('COURIER')` và chỉ đơn của chính mình; bảng quyền e2e thêm 5 route |
| V. Chịu được mất mạng | Đạt. Bản sao tuyến trên máy, Chỉ đường chỉ cần địa chỉ; Chốt tuyến cần mạng và báo rõ |
| VI. Trung tính, không lộ bí mật | Đạt. Tên và địa chỉ công ty là dữ liệu cấu hình do quản lý nhập; không có khóa nào mới |
| VII. Riêng tư vị trí | Đạt. Hệ thống không thu vị trí; chỉ app bản đồ của máy tự dùng vị trí khi chưa có địa chỉ công ty |
| VIII. Đơn giản, thư viện có lý do | Không thêm thư viện |
| IX. Cấu trúc | Đạt, theo bảng dưới |

## Project Structure

```text
backend/
├── prisma/migrations/<timestamp>_daily_route/
├── src/settings/                 # GET, PUT /settings
├── src/routes/                   # GET /me/route, POST /me/route/confirm, GET /routes
│   ├── dto/
│   ├── routes.module.ts, routes.controller.ts, courier-route.controller.ts
│   └── routes.service.ts         # Ghép thứ tự đã chốt với đơn đang giữ, tính trạng thái
├── test/                         # settings, routes e2e; bảng quyền; support pool có thời gian chờ
├── jest.config.ts, .env.example  # thử lại test e2e, connect_timeout
Makefile                          # chờ SELECT 1 qua cổng máy trước khi migrate

packages/core/lib/src/routes/route_legs.dart   # Chặng và cảnh báo, dùng chung
packages/core/test/routes/

apps/admin/lib/features/settings/{data,presentation}/
apps/admin/lib/features/staff/presentation/   # Nút Xem tuyến, màn tuyến của nhân viên
apps/admin/lib/app/                           # Thêm mục Cài đặt vào thanh bên

apps/mobile/lib/features/assigned_orders/
├── data/route_repository.dart, maps_links.dart
└── presentation/{screens,widgets}/           # Tuyến trong mục Theo ngày
```

**Structure Decision**: Tuyến là module riêng `routes` đọc bảng đơn qua Prisma, không gọi vào `orders` hay `courier-orders`; trạng thái Cần chốt lại tính ra khi đọc (research R4) nên các thao tác của Phase 3 không phải biết tới tuyến. `routeLegs` vào `packages/core` vì cả hai ứng dụng dùng (chuẩn cấu trúc mục 5); tạo đường link Maps chỉ app nhân viên dùng nên nằm ở app.

## Phân công

Claude làm toàn bộ, không giao Codex: phần app nhân viên phải giữ đúng bộ thiết kế đã duyệt và Codex không chạy được Dart trong sandbox.

## Complexity Tracking

Không có ngoại lệ.
