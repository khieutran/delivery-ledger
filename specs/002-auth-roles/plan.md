# Implementation Plan: Phase 1 - Đăng nhập, vai trò và hồ sơ nhân viên

**Branch**: `002-auth-roles` | **Date**: 2026-11-07 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/002-auth-roles/spec.md`

## Summary

Thêm đăng nhập bằng số điện thoại và mật khẩu, phiên lưu ở máy chủ để thu hồi được ngay, và phân quyền mặc định từ chối bằng guard toàn cục. Trang quản lý có quản lý tài khoản nhân viên. App nhân viên có cổng đăng nhập trước các màn hình hiện có. Logic phiên và các màn hình chung nằm trong `packages/core`. Quyết định và lý do nằm ở [research.md](./research.md).

## Technical Context

**Language/Version**: TypeScript trên Node 24; Dart 3.10 và Flutter 3.38.10

**Primary Dependencies**: NestJS 12, Prisma 7.10.1, `node:crypto`; thêm `flutter_secure_storage` 11.2.0

**Storage**: PostgreSQL 18; thông tin phiên trên máy qua `flutter_secure_storage`

**Testing**: Jest chạy backend đã biên dịch qua tiến trình con với PostgreSQL thật (Jest 29 không nạp được NestJS 12 vì là ESM); `flutter test`; `make check`

**Target Platform**: Backend Linux bằng Docker; admin trên trình duyệt; mobile trên Android

**Project Type**: Monorepo gồm mobile app, web app, thư viện dùng chung và web service

**Performance Goals**: Đăng nhập dưới 30 giây tính cả thao tác người dùng (SC-001); về màn hình đăng nhập trong 5 giây sau yêu cầu bị từ chối (SC-004)

**Constraints**: `npm ci --ignore-scripts` nên không dùng thư viện cần biên dịch; app vẫn mở được màn hình cục bộ khi mất mạng; chưa có HTTPS

**Scale/Scope**: 1 quản lý, 1 nhân viên, dữ liệu giả

## Constitution Check

*GATE: kiểm tra trước Phase 0 research, kiểm tra lại sau Phase 1 design.*

| Nguyên tắc | Đánh giá | Kết quả |
|---|---|---|
| I. Đặc tả trước | Có spec đã duyệt; tasks và analyze trước khi implement; nhánh riêng | Đạt |
| II. Test trước | Mỗi hành vi có test viết trước; bảng quyền có test đủ mọi ô | Đạt |
| III. Tiền do server tính | Phase này chưa có logic tiền | Không áp dụng |
| IV. Phân quyền ở backend | Guard toàn cục mặc định từ chối; thiếu khai báo quyền cũng bị từ chối; test theo từng vai trò | Đạt |
| V. Chịu mất mạng | Mất mạng không đăng xuất; màn hình cục bộ vẫn dùng được | Đạt |
| VI. Trung tính, không lộ bí mật | Mật khẩu chỉ lưu dạng băm; mật khẩu mẫu chỉ dùng cho dữ liệu giả và bị chặn ở production | Đạt |
| VII. Riêng tư vị trí | Chưa thu vị trí | Không áp dụng |
| VIII. Đơn giản | Dùng `node:crypto`; không thêm JWT, Passport hay thư viện kiểm tra dữ liệu. Thư viện mới duy nhất là `flutter_secure_storage`, cần cho FR-008 | Đạt |

Sau thiết kế: không phát sinh vi phạm.

## Project Structure

### Documentation (this feature)

```text
specs/002-auth-roles/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/auth.openapi.yaml
├── checklists/requirements.md
└── tasks.md            # do bước tasks tạo
```

### Source Code (repository root)

```text
backend/src/
├── auth/               # guard, decorator, session, password, login, logout, dto/
├── users/              # hồ sơ, đổi mật khẩu, quản lý nhân viên, dto/
├── security-log/       # ghi nhật ký bảo mật
├── cli/                # lệnh đặt lại mật khẩu quản lý
└── seed/               # thêm mật khẩu mẫu
backend/prisma/migrations/
packages/core/lib/src/
├── network/            # ApiClient
└── auth/               # SessionController, SessionStore, màn hình đăng nhập, đổi mật khẩu, hồ sơ
apps/admin/lib/features/ # auth, home, staff
apps/mobile/lib/features/ # auth, connection
```

**Structure Decision**: Giữ cấu trúc của Phase 0. Theo `docs/structure-standard.md`. Đăng nhập, đổi mật khẩu và hồ sơ giống nhau ở hai ứng dụng nên nằm trong `packages/core/lib/src/auth/`.

## Rủi ro kỹ thuật cần xử lý trong phase

1. Test đơn vị của guard phải chạy trên code đã biên dịch, vì Jest 29 không nạp được NestJS 12.
2. `flutter_secure_storage` trên web không an toàn bằng trên điện thoại và có thể cần HTTPS khi chạy ngoài `localhost`. Chấp nhận ở phase này, xem research.
3. Màn hình hiện có của app không gọi backend, nên phải chủ động kiểm tra phiên để phát hiện tài khoản bị khóa.

## Complexity Tracking

Không có vi phạm cần giải trình.
