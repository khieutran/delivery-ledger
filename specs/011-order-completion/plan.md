# Implementation Plan: Hoàn thành đơn, thu tiền và tính công (Phase 6)

**Branch**: `011-order-completion` | **Date**: 2026-11-11 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/011-order-completion/spec.md` (chủ dự án duyệt 2026-11-11 kèm sửa: 3 ảnh bắt buộc, phiếu đối soát, đơn đầu theo tuyến, điều kiện chốt ca).

## Summary

Nhân viên hoàn thành đơn đã Tới nơi bằng 3–5 ảnh báo cáo (bắt buộc Trước, Sau, Toàn cảnh) và một bản thanh toán (tiền mặt, chuyển khoản qua VietQR kèm ảnh, hoặc không thu thêm); ảnh gửi từng cái rồi gửi hoàn thành, chịu mất mạng như Phase 5 (R1, R6). Máy chủ tính công mỗi đơn theo bảng giá có ngày hiệu lực, đơn đầu theo thứ tự tuyến, lưu số tiền và mức áp dụng (R2). Nhân viên chốt ca khi tab Đang giao hết đơn (R3). Quản lý tick đơn và tạo phiếu đối soát (R4), cài tài khoản nhận tiền và bảng giá công. VietQR tạo trên máy, không cần mạng (R5).

## Technical Context

**Language/Version**: TypeScript (NestJS, Prisma) cho backend; Dart 3.10, Flutter 3.38.10 cho app nhân viên, trang quản lý, package dùng chung.

**Primary Dependencies**: Có sẵn: NestJS, Prisma, PostgreSQL, Hive, image_picker, geolocator. Thêm `qr_flutter` vào `packages/core` để vẽ mã VietQR (R5; lý do: vẽ QR đúng chuẩn là việc lớn, gói phổ biến, không cần mạng).

**Storage**: PostgreSQL: một migration (enum, 6 bảng mới, 3 cột cài đặt, dòng bảng giá mặc định); ảnh trên đĩa qua `PhotoStore` có sẵn; Hive trên máy: `completion_drafts`, `completion_ops`.

**Testing**: Jest e2e trên postgres-test cho backend (có test biên tiền, phân quyền); `flutter_test` cho core, app, web; chạy thử máy ảo theo quickstart.

**Target Platform**: Backend Docker; Android (máy ảo API 36); trang quản lý Flutter Web.

**Project Type**: Monorepo: backend, mobile app, web admin, package dùng chung.

**Performance Goals**: Hoàn thành đơn dưới 30 giây khi đủ ảnh (SC-002); hoàn thành mất mạng đồng bộ trong 30 giây khi có mạng (SC-005).

**Constraints**: Tiền chỉ tính ở máy chủ (nguyên tắc III), số nguyên VND; mọi API kiểm quyền (IV); mất mạng không mất ảnh, không trùng (V); ảnh có thời hạn lưu (VII); dữ liệu ngân hàng là cấu hình giả (VI).

**Scale/Scope**: 1 quản lý, 1 nhân viên, khoảng 5–20 đơn mỗi ngày, mỗi đơn 3–6 ảnh.

## Constitution Check

| Nguyên tắc | Kết quả |
|---|---|
| I. Đặc tả trước | Đạt. Spec chủ dự án duyệt 2026-11-11 kèm sửa |
| II. Test trước | Đạt, task test đứng trước task code (tasks.md) |
| III. Tiền do server tính | Đạt. Công, còn phải thu, tổng ca, tổng phiếu đều do máy chủ tính; bảng giá có hiệu lực theo ngày; đơn lưu số tiền và `rateId`; test biên FR-015 |
| IV. Phân quyền ở backend | Đạt. Route nhân viên `COURIER` chỉ đơn của mình; route quản lý `ADMIN`; bảng phân quyền e2e cập nhật |
| V. Chịu được mất mạng | Đạt. Bản nháp và hàng chờ Hive; mã do app sinh; thẻ "Chưa đồng bộ"; chốt ca cần mạng có báo rõ |
| VI. Trung tính, không lộ bí mật | Đạt. Tài khoản ngân hàng nằm ở cài đặt, dữ liệu giả; không gọi dịch vụ QR bên ngoài |
| VII. Riêng tư vị trí | Đạt. Vị trí chỉ gắn ảnh lúc chụp; ảnh lưu 12 tháng, ảnh mồ côi 7 ngày |
| VIII. Đơn giản | Đạt. Một gói mới (`qr_flutter`) có lý do; dùng lại `PhotoStore`, `RetentionService`, mẫu hàng chờ của Phase 5 |
| IX. Cấu trúc | Đạt, theo bảng dưới; module backend mới `completions`, `earnings`; tính năng app mới `completion`, `shift`; tính năng web mới `reconciliation` |

## Project Structure

### Documentation (this feature)

```text
specs/011-order-completion/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md
├── contracts/api.md, contracts/ui.md
├── checklists/requirements.md
└── tasks.md
```

### Source Code (repository root)

```text
backend/
├── prisma/schema.prisma, prisma/migrations/<ts>_order_completion/   # enum, bảng mới, cột cài đặt, bảng giá mặc định
├── src/completions/                     # MỚI
│   ├── completions.module.ts
│   ├── courier-completions.controller.ts  # POST /me/orders/:id/photos, /complete
│   ├── completion-photos.controller.ts    # GET /completion-photos/:id
│   ├── completions.service.ts
│   └── dto/completion.dto.ts
├── src/earnings/                        # MỚI: công, bảng giá, ca, phiếu
│   ├── earnings.module.ts
│   ├── wage-calculator.ts (+ .spec.ts)  # hàm thuần
│   ├── wages.service.ts                 # tính và tính lại theo ngày
│   ├── wage-rates.controller.ts / .service.ts
│   ├── shifts.controller.ts (me/shift, me/shifts), shifts-admin.controller.ts (shifts)
│   ├── shifts.service.ts
│   ├── reconciliations.controller.ts / .service.ts
│   └── dto/*.dto.ts
├── src/settings/                        # SỬA: tài khoản nhận tiền, GET /me/payment-account
├── src/courier-orders/, src/orders/     # SỬA: trả completion, wage, dueVnd; lọc reconciled
├── src/runs/runs.service.ts             # SỬA: sửa km thì tính lại công; RetentionService dọn ảnh mới
└── test/completion*.e2e-spec.ts, wages.e2e-spec.ts, shifts.e2e-spec.ts, reconciliations.e2e-spec.ts, permission-matrix (sửa)

packages/core/lib/src/
├── payments/vietqr.dart (+ test), payments/banks.dart, payments/vietqr_view.dart  # MỚI
└── shared formatters nếu cần

apps/mobile/lib/features/
├── completion/                          # MỚI
│   ├── data/completion_draft_store.dart, completion_queue.dart, completion_repository.dart
│   └── presentation/{controllers/completion_controller.dart, screens/report_photos_screen.dart, screens/payment_screen.dart}
├── shift/                               # MỚI
│   ├── data/shift_repository.dart
│   └── presentation/{controllers/shift_controller.dart, screens/shift_screen.dart}
├── assigned_orders/                     # SỬA: courier_order (dueVnd, completion, wage), delivery_card, today_view, detail screen, controller (đếm Hoàn thành)
└── more/presentation/screens/more_page.dart  # SỬA: mục Ca làm

apps/admin/lib/features/
├── reconciliation/                      # MỚI: trang Đối soát, phiếu, ca
├── orders/                              # SỬA: chi tiết đơn có mục Hoàn thành; lọc đối soát
└── settings/                            # SỬA: tài khoản nhận tiền, bảng giá công
```

**Structure Decision**: Theo `docs/structure-standard.md` (chia theo tính năng; module backend mỗi tính năng một thư mục). `earnings` gom công, bảng giá, ca, phiếu vì cùng xoay quanh tiền công và đối soát, tránh phụ thuộc vòng giữa bốn module nhỏ.

## Complexity Tracking

| Điểm khác thường | Vì sao cần | Cách đơn giản hơn bị loại vì |
|---|---|---|
| Tính lại "đơn đầu" của cả ngày khi có đơn hoàn thành, bị lấy lại hay sửa km | Đơn đầu theo thứ tự tuyến (chủ dự án chốt) nhưng các đơn hoàn thành không theo thứ tự | Gán cố định lúc hoàn thành: sai khi đơn đầu tuyến hoàn thành sau |
| Ảnh gửi riêng trước bản hoàn thành | Giới hạn 3 MB mỗi yêu cầu, mạng yếu ngoài đường | Gửi một lần: vượt giới hạn, gửi lại cả bó khi đứt |
