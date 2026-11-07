# Implementation Plan: Gói, bảng giá và nhận đơn trên trang quản lý

**Branch**: `005-order-intake` | **Date**: 2026-11-07 | **Spec**: [spec.md](spec.md)

## Summary

Backend thêm danh mục gói, mẫu và đơn hàng có phân quyền quản lý. Trang quản lý thêm danh sách đơn lọc theo quận/huyện, tạo và sửa đơn, nhập file Excel có bước xem trước, và màn bảng giá, mẫu. Quy tắc đọc tin nhắn và đọc dòng bảng Excel nằm trong `packages/core` để trang quản lý và app nhân viên dùng chung. File `.xlsx` được giải mã ngay trên trang quản lý, backend nhận dữ liệu đã tách trường và kiểm tra lại.

## Technical Context

**Language/Version**: TypeScript 5.9 trên Node 24, Dart 3.10 với Flutter 3.38.10

**Primary Dependencies**: NestJS 12, Prisma 7.10.1, PostgreSQL 18; Flutter Web; thêm `excel` 4.0.6 và `file_selector` 1.1.0 cho `apps/admin`

**Storage**: PostgreSQL, thay đổi qua migration Prisma

**Testing**: Jest e2e với PostgreSQL thật như Phase 1; `flutter_test` cho core và admin

**Target Platform**: Trang quản lý trên Chrome máy tính, backend trong Docker

**Project Type**: Monorepo gồm web, mobile, package dùng chung và backend

**Performance Goals**: Lọc 500 đơn dưới 1 giây; nhập 500 dòng trong một lần lưu

**Constraints**: Tối đa 500 dòng mỗi file, 2 MB; tiền là số nguyên VND; chỉ quản lý dùng

**Scale/Scope**: 1 quản lý, vài trăm đơn mỗi tháng

## Constitution Check

| Nguyên tắc | Kết quả |
|---|---|
| I. Đặc tả trước | Đạt |
| II. Test trước | Đạt, mỗi task code có task test đứng trước |
| III. Tiền do server tính | Đạt. Giá bán do quản lý nhập hoặc lấy từ bảng giá, server kiểm tra và lưu số nguyên. Phase này không tính phí giao |
| IV. Phân quyền ở backend | Đạt, mọi route mới `@Roles('ADMIN')`, thêm vào bảng quyền e2e |
| V. Chịu được mất mạng | Không áp dụng, chỉ trang quản lý. App nhân viên không đổi |
| VI. Trung tính, không lộ bí mật | Đạt, dữ liệu mẫu giả |
| VII. Riêng tư vị trí | Không liên quan |
| VIII. Đơn giản, thư viện có lý do | `excel`: đọc `.xlsx` thuần Dart, chạy được trên web. `file_selector`: chọn file trên web, do đội Flutter duy trì |
| IX. Cấu trúc | Đạt, theo bảng bên dưới |

## Project Structure

```text
backend/
├── prisma/migrations/<timestamp>_order_intake/
├── src/catalog/                  # Gói, mẫu và hàng hóa của mẫu
│   ├── dto/
│   ├── catalog.module.ts
│   ├── packages.controller.ts, packages.service.ts
│   └── templates.controller.ts, templates.service.ts
├── src/orders/                   # Khách, đơn, hàng hóa của đơn, lượt nhập
│   ├── dto/
│   ├── districts.ts              # Danh sách quận/huyện hợp lệ
│   ├── orders.module.ts
│   ├── orders.controller.ts, orders.service.ts
│   └── order-import.service.ts
├── src/seed/seed.ts              # Thêm 7 gói và các mẫu
└── test/                         # catalog, orders, order-import e2e; bảng quyền

packages/core/lib/src/orders/
├── order_text_parser.dart        # Chuyển từ apps/mobile, sửa "2h chiều"
├── order_draft.dart              # Dữ liệu đơn đã đọc, dùng cho cả hai app
├── order_table_row.dart          # Một dòng bảng 12 cột thành OrderDraft
├── districts.dart                # Danh sách và chuẩn hóa quận/huyện
└── vnd.dart                      # Đọc và định dạng tiền
packages/core/test/orders/

apps/admin/lib/
├── app/admin_shell.dart          # Thanh điều hướng: Đơn hàng, Bảng giá, Nhân viên
├── features/catalog/{data,presentation}/
└── features/orders/
    ├── data/                     # orders_repository, xlsx_reader
    └── presentation/{screens,widgets,controllers}/
apps/admin/test/features/{catalog,orders}/

apps/mobile/lib/core/utils/text_parser.dart   # Xóa, app dùng parser trong core
```

**Structure Decision**: Giải mã `.xlsx` chỉ ở `apps/admin` để app nhân viên không phải mang thư viện Excel. Quy tắc đọc từng ô nằm trong core. Danh sách quận/huyện có ở core (để hiển thị, chuẩn hóa) và ở backend (để kiểm tra), giữ khớp bằng test đọc cùng một danh sách mẫu.

## Complexity Tracking

| Điểm | Lý do |
|---|---|
| Danh sách quận/huyện lặp ở Dart và TypeScript | Hai ngôn ngữ, không dùng chung được mã. Có test đối chiếu hai danh sách |
