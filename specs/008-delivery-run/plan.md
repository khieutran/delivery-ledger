# Implementation Plan: Chạy chuyến giao thật

**Branch**: `008-delivery-run` | **Date**: 2026-11-09 | **Spec**: [spec.md](spec.md)

## Summary

Đơn trên tuyến có thêm hai trạng thái Đang tới và Đã tới. Backend thêm module `runs` lưu lượt chạy (xuất phát, tới nơi, hủy), điểm vị trí, ảnh tới nơi và km (GPS và đã sửa); mọi thao tác nhận lại không trùng để app gửi lại sau khi mất mạng. Cài đặt có thêm ngưỡng cảnh báo trễ; máy chủ tính Sắp trễ, Trễ khi đọc. App nhân viên thêm phần chạy đơn vào tính năng `assigned_orders`: Xuất phát, ghi vị trí bằng dịch vụ nền có thông báo, tính km trên máy, Tới nơi chụp ảnh và xác nhận km, hàng chờ khi mất mạng, nhắc trễ đặt sẵn trên máy. Trang quản lý thêm lọc trạng thái, Trễ, và hiện km, ảnh, giờ chạy trong tuyến của nhân viên.

## Technical Context

**Language/Version**: TypeScript 5.9 trên Node 24, Dart 3.10 với Flutter 3.38.10

**Primary Dependencies**: NestJS 12, Prisma 7.10.1, PostgreSQL 18. App nhân viên thêm `geolocator` 14.1.x, `image_picker` 1.2.x, `flutter_local_notifications` 22.3.x, `timezone` 0.11.x (lý do ở research R1, R3, R6). Backend không thêm thư viện. Trang quản lý thêm `url_launcher` 6.3.x (bản app nhân viên đang dùng) để mở vị trí chụp ảnh trên Google Maps ở thẻ mới; core thêm `HttpApiClient.bytes()` để tải ảnh kèm token, không thêm thư viện.

**Storage**: PostgreSQL qua migration; file ảnh trong Docker volume `uploads` (`UPLOAD_DIR`); Hive trên app (lượt chạy đang mở, điểm chưa gửi, hàng chờ)

**Testing**: Jest e2e với PostgreSQL thật; `flutter_test` cho admin, mobile (giả lập luồng vị trí, máy ảnh, bộ hẹn nhắc qua lớp giao diện); máy ảo Android với `adb emu geo fix`; một máy Android thật cuối phase

**Target Platform**: Trang quản lý trên Chrome; app nhân viên Android 10 trở lên

**Project Type**: Monorepo gồm web, mobile, package dùng chung và backend

**Performance Goals**: Xuất phát và Tới nơi phản hồi tức thì trên máy (lưu cục bộ trước); đồng bộ trong 1 phút khi có mạng; ghi vị trí mỗi 5 giây hoặc 10 m

**Constraints**: Chỉ ghi vị trí khi có lượt chạy đang mở; không xin quyền vị trí nền; không gọi dịch vụ bản đồ trả phí; ảnh ≤ 1,5 MB; mọi thao tác chạy đơn làm được khi mất mạng

**Scale/Scope**: Vài nhân viên, dưới 15 đơn mỗi người mỗi ngày, mỗi lượt vài trăm điểm vị trí

## Constitution Check

| Nguyên tắc | Kết quả |
|---|---|
| I. Đặc tả trước | Đạt; km, quyền sửa km, ngưỡng trễ đã chốt; thời hạn lưu giữ là đề xuất ghi trong spec, chủ dự án duyệt spec 2026-11-09 |
| II. Test trước | Đạt, mỗi task code có task test đứng trước |
| III. Tiền do server tính | Đạt. Phase này chưa tính tiền; km lưu bằng số nguyên mét để Phase 6 tính phụ phí ở server |
| IV. Phân quyền ở backend | Đạt. `/me/runs*` `@Roles('COURIER')` và chỉ đơn mình đang giữ; `PATCH /runs/:id/km` `@Roles('ADMIN')`; `GET /runs/:id/photo` kiểm chủ lượt hoặc quản lý; bảng quyền thêm 7 route |
| V. Chịu được mất mạng | Đạt. `RunQueue` trong Hive, id lượt do app sinh, điểm có `seq`, máy chủ nhận lại không trùng; "Chưa đồng bộ" hiện trên đơn |
| VI. Trung tính, không lộ bí mật | Đạt. Ảnh và `UPLOAD_DIR` ngoài git, ngoài image; không khóa mới |
| VII. Riêng tư vị trí | Đạt. Chỉ ghi khi có lượt mở, dịch vụ nền có thông báo thường trực, giải thích trước khi xin quyền, không xin quyền vị trí nền; điểm giữ 30 ngày, ảnh 12 tháng, `RetentionService` tự xóa; quản lý không xem vị trí trực tiếp |
| VIII. Đơn giản, thư viện có lý do | Bốn thư viện cho app nhân viên, lý do ở research; trang quản lý thêm `url_launcher` để mở vị trí chụp; backend không thêm thư viện (ảnh gửi base64, dọn dữ liệu bằng `setInterval`) |
| IX. Cấu trúc | Đạt, theo bảng dưới; cập nhật `docs/structure-standard.md` lên 1.7 |

## Project Structure

```text
backend/
├── prisma/migrations/<timestamp>_delivery_run/
├── src/runs/
│   ├── dto/                       # parse đầu vào, toRun()
│   ├── runs.module.ts             # exports RunsService.closeOpenRun cho orders
│   ├── courier-runs.controller.ts # /me/runs*
│   ├── runs.controller.ts         # PATCH /runs/:id/km, GET /runs/:id/photo
│   ├── runs.service.ts            # xuất phát, điểm, tới nơi, hủy, sửa km
│   ├── photo-store.ts             # ghi, đọc, xóa file trong UPLOAD_DIR
│   └── retention.service.ts       # xóa điểm > 30 ngày, ảnh > 12 tháng
├── src/orders/                    # lọc ON_THE_WAY, ARRIVED, late; đóng lượt khi chia lại, bỏ chia, hủy
├── src/courier-orders/            # đơn đang giữ gồm trạng thái mới, kèm run; chặn từ chối khi đang chạy
├── src/routes/                    # tuyến gồm trạng thái mới, điểm dừng kèm run, late
├── src/settings/                  # lateMinutes
├── src/config/env.validation.ts   # UPLOAD_DIR
├── docker-compose.yml             # volume uploads
└── test/                          # runs, retention e2e; bảng quyền

apps/mobile/
├── android/app/src/main/AndroidManifest.xml   # quyền vị trí, dịch vụ nền vị trí, máy ảnh, thông báo, báo thức chính xác
└── lib/features/assigned_orders/              # chạy đơn nằm chung tính năng đơn được giao
    ├── data/
    │   ├── run.dart, run_repository.dart, run_queue.dart
    │   ├── track_meter.dart       # lọc điểm, cộng km, trạng thái GPS (thuần, test kỹ)
    │   ├── location_tracker.dart  # bọc geolocator; giao diện để test thay bằng luồng giả
    │   ├── photo_taker.dart       # bọc image_picker và một lần đọc vị trí
    │   └── late_reminders.dart    # đặt, hủy nhắc bằng flutter_local_notifications
    └── presentation/
        ├── controllers/run_controller.dart
        └── widgets/ (run_actions.dart, arrive_sheet.dart, location_consent_dialog.dart)

apps/admin/lib/features/orders/             # lọc Đang tới, Đã tới, Trễ; nhãn trễ
apps/admin/lib/features/staff/presentation/ # tuyến: giờ chạy, km, ảnh, sửa km
apps/admin/lib/features/settings/           # ô cảnh báo trễ
```

**Structure Decision**: Lượt chạy là module riêng `runs`. Khi quản lý chia lại, bỏ chia hoặc hủy đơn, `orders` gọi `RunsService.closeOpenRun(tx, …)` trong cùng giao dịch (`orders` → `runs`, không vòng). `courier-orders` và `routes` đọc bảng `runs` qua Prisma để gắn `run` vào đơn, giống cách `routes` đọc bảng đơn ở Phase 4. Ở app, phần chạy đơn nằm trong tính năng `assigned_orders` vì nó gắn vào thẻ tuyến và dùng `CourierOrder`; tách thành tính năng riêng sẽ phải import phần bên trong của nhau, trái chuẩn cấu trúc mục 4. `track_meter` chỉ app dùng nên không đưa vào `packages/core`.

## Phân công

Claude làm toàn bộ: phần app nhân viên cần chạy Dart và máy ảo, Codex không làm được trong sandbox.

## Complexity Tracking

Không có ngoại lệ.
