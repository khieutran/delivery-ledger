# Implementation Plan: Phase 0 - Nền tảng hệ thống

**Branch**: `001-monorepo-foundation` | **Date**: 2026-11-06 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/001-monorepo-foundation/spec.md`

## Summary

Tổ chức lại repo thành monorepo, dựng backend NestJS và PostgreSQL chạy bằng Docker Compose, có migration và dữ liệu giả cho 1 quản lý và 1 nhân viên. Trang quản lý Flutter Web và app hiện tại cùng dùng một phần kiểm tra kết nối trong `packages/core`, gọi `GET /health`. Một lệnh `make check` chạy kiểm tra toàn repo. Quyết định và lý do nằm ở [research.md](./research.md).

## Technical Context

**Language/Version**: TypeScript trên Node 24 LTS; Dart và Flutter 3.38.10 (nâng từ 3.24.5; từ 3.41.9 trở lên cần macOS 14 trên máy phát triển này)

**Primary Dependencies**: NestJS 12, Prisma 7.10.1 (bản ổn định, không dùng 8.0.0-rc), gói `http` cho Dart

**Storage**: PostgreSQL 18, dữ liệu trong Docker volume. App hiện tại vẫn dùng Hive

**Testing**: Jest và Supertest cho backend, gồm test tích hợp với PostgreSQL thật; `flutter test` cho `packages/core`, `apps/mobile`, `apps/admin`

**Target Platform**: Backend trên Linux bằng Docker; admin trên trình duyệt; mobile trên Android. iOS hoãn vì máy chưa có Xcode

**Project Type**: Monorepo gồm mobile app, web app, thư viện dùng chung và web service

**Performance Goals**: Trạng thái kết nối hiện trong 3 giây (SC-002)

**Constraints**: Ứng dụng dừng chờ sau 5 giây để báo mất kết nối trong 10 giây (SC-003); `make check` dưới 10 phút (SC-006)

**Scale/Scope**: 1 quản lý, 1 nhân viên, dữ liệu giả

## Constitution Check

*GATE: kiểm tra trước Phase 0 research, kiểm tra lại sau Phase 1 design.*

| Nguyên tắc | Đánh giá | Kết quả |
|---|---|---|
| I. Đặc tả trước | Có spec, plan; tasks và analyze trước khi implement; nhánh riêng | Đạt |
| II. Test trước | Mỗi hành vi có test viết trước trong `tasks.md` | Đạt |
| III. Tiền do server tính | Phase này chưa có logic tiền | Không áp dụng |
| IV. Phân quyền ở backend | `GET /health` công khai theo FR-003 và không lộ thông tin nhạy cảm. Chưa có API nào khác. Phase 1 thêm cơ chế mặc định từ chối | Đạt |
| V. Chịu mất mạng | Chưa có thao tác nghiệp vụ; ứng dụng xử lý mất kết nối không treo | Đạt |
| VI. Trung tính, không lộ bí mật | `.env` ngoài git, có `.env.example`; dữ liệu giả; `gitleaks` trong `make check` | Đạt |
| VII. Riêng tư vị trí | Chưa thu vị trí | Không áp dụng |
| VIII. Đơn giản | Dùng pub workspace có sẵn thay cho Melos; `/health` tự viết thay cho thư viện; `make` thay cho công cụ điều phối | Đạt |

Sau thiết kế: không phát sinh vi phạm.

## Project Structure

### Documentation (this feature)

```text
specs/001-monorepo-foundation/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/health.openapi.yaml
├── checklists/requirements.md
└── tasks.md            # do bước tasks tạo
```

### Source Code (repository root)

```text
apps/
├── mobile/             # app hiện tại, chuyển nguyên trạng (package so_giao_hang)
└── admin/              # Flutter Web mới
packages/
└── core/               # HealthClient, màn hình trạng thái kết nối dùng chung
backend/
├── src/                # health, cấu hình môi trường, kết nối Prisma, seed
├── prisma/             # schema, migrations
├── test/               # test tích hợp
├── Dockerfile
├── docker-compose.yml
└── .env.example
.github/workflows/ci.yml
Makefile                # up, down, seed, check
pubspec.yaml            # pub workspace
```

**Structure Decision**: Một repo cho toàn hệ thống. Các gói Dart nằm trong một pub workspace để dùng chung phiên bản. Backend độc lập với phần Dart.

## Rủi ro kỹ thuật cần xử lý trong phase

1. Flutter 3.47.9 không chạy trên máy này (macOS 13, Intel) vì Dart VM yêu cầu macOS 14; các bản đã thử từ 3.41.9 trở lên cũng vậy. Flutter 3.38.10 chạy được và được cài riêng, không ghi đè `~/flutter`.
2. `hive_generator` và `build_runner` cũ có thể xung đột với Dart mới. Các file `*.g.dart` đã có sẵn nên có thể gỡ hai gói này nếu cần, vì Hive sẽ bị thay ở các phase sau.
3. Android chặn HTTP thường, nên chỉ bản debug được bật `usesCleartextTraffic`.

## Complexity Tracking

Không có vi phạm cần giải trình.
