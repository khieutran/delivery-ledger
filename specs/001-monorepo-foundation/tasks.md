# Tasks: Phase 0 - Nền tảng hệ thống

**Input**: Tài liệu thiết kế trong `specs/001-monorepo-foundation/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/health.openapi.yaml, quickstart.md

**Tests**: Bắt buộc theo nguyên tắc II. Task test đứng trước task triển khai và phải được thấy fail trước khi làm tiếp.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Chạy song song được (khác file, không phụ thuộc task chưa xong)
- **[Story]**: User story trong spec.md

---

## Phase 1: Setup

**Purpose**: Xác nhận công cụ và dựng khung backend

- [x] T001 Cài Flutter 3.47.9 vào `~/flutter-3.47.9` (không đụng `~/flutter`), chạy `flutter doctor` và build thử một app mẫu cho Android trên máy này; nếu không chạy được thì chọn bản mới nhất chạy được, ghi phiên bản và lý do vào `specs/001-monorepo-foundation/research.md`
- [x] T002 Tạo `.tool-versions` ở gốc repo ghi phiên bản Flutter đã chốt và Node 24
- [x] T003 Dựng dự án NestJS 12 trong `backend/` với TypeScript strict, ghim Prisma 7.10.1 và mọi phiên bản trong `backend/package.json`; xác nhận theo tài liệu Prisma 7 có cần `backend/prisma.config.ts` và `@prisma/adapter-pg` không, cần thì thêm
- [x] T004 [P] Cấu hình ESLint và Jest cho backend trong `backend/eslint.config.mjs` và `backend/jest.config.ts`
- [x] T005 [P] Bổ sung `.gitignore` gốc cho `backend/node_modules/`, `backend/dist/`, `backend/.env` trong `.gitignore`

---

## Phase 2: Foundational

**Purpose**: Cấu hình môi trường, hạ tầng chạy và cấu trúc dữ liệu lõi cho backend, chặn mọi story

- [x] T006 Viết test cho hàm kiểm tra cấu hình: đủ mục thì qua, thiếu mục thì lỗi nêu đúng tên mục, trong `backend/src/config/env.validation.spec.ts`; chạy và thấy fail
- [x] T007 Viết hàm kiểm tra cấu hình cho `DATABASE_URL`, `PORT`, `APP_ENV`, `CORS_ORIGINS` trong `backend/src/config/env.validation.ts` và nối vào `backend/src/app.module.ts`
- [x] T008 Tạo `backend/.env.example` liệt kê đủ các mục, chỉ dùng giá trị mẫu, `CORS_ORIGINS=http://localhost:8080`
- [x] T009 Viết `scripts/test-startup.sh` kiểm thử khởi động thật: thiếu `backend/.env` thì `make up` báo rõ; migration lỗi thì container backend dừng với mã lỗi và server không nhận kết nối; cổng 3000 bị chiếm thì `make up` báo rõ và không treo; chạy và thấy fail
- [x] T010 Tạo `backend/Dockerfile` nhiều tầng trên Node 24, lệnh chạy là `prisma migrate deploy` rồi khởi động server, migration lỗi thì container dừng
- [x] T011 Tạo `backend/docker-compose.yml` gồm PostgreSQL 18 Alpine với named volume và healthcheck, service backend phụ thuộc cơ sở dữ liệu khỏe, cùng service `postgres-test` trong Compose profile `test` để không chạy trên VM
- [x] T012 Tạo `Makefile` gốc với `up` (`docker compose up -d --build --wait`), `down`, `seed`, kèm thông báo rõ khi thiếu `backend/.env` hoặc cổng bị chiếm
- [x] T013 Viết test ràng buộc: trùng `phone` bị từ chối, `phone` sai 10 chữ số bị từ chối, `full_name` rỗng bị từ chối, trong `backend/test/user-schema.e2e-spec.ts`
- [x] T014 Định nghĩa model `User` và enum `user_role` theo `data-model.md` trong `backend/prisma/schema.prisma`
- [x] T015 Tạo migration đầu tiên, gồm ràng buộc `CHECK` cho `phone` và `full_name`, trong `backend/prisma/migrations/`; sau đó `scripts/test-startup.sh` phải pass

**Checkpoint**: Hạ tầng sẵn sàng

---

## Phase 3: User Story 1 - Khởi động backend bằng một lệnh (P1)

**Goal**: Một lệnh có backend và cơ sở dữ liệu, `/health` báo đúng tình trạng

**Independent Test**: Kịch bản 1, 2, 3, 6 trong `quickstart.md`

### Tests (viết trước, phải fail)

- [x] T016 [P] [US1] Viết test hợp đồng `GET /health` trả 200 đúng schema, không có trường thừa, không cần đăng nhập, trong `backend/test/health.e2e-spec.ts`
- [x] T017 [P] [US1] Viết test trả 503 với `status: error`, `database: down` khi không truy vấn được cơ sở dữ liệu trong `backend/src/health/health.service.spec.ts`
- [x] T018 [P] [US1] Viết test CORS: origin trong `CORS_ORIGINS` được phép, origin lạ bị từ chối, trong `backend/test/cors.e2e-spec.ts`

### Implementation

- [x] T019 [US1] Tạo `PrismaService` có vòng đời kết nối trong `backend/src/prisma/prisma.service.ts` và `backend/src/prisma/prisma.module.ts`, dùng cách kết nối đã xác nhận ở T003
- [x] T020 [US1] Tạo `HealthService` chạy `SELECT 1` và đọc phiên bản từ package trong `backend/src/health/health.service.ts`
- [x] T021 [US1] Tạo `HealthController` trả 200 hoặc 503 theo `contracts/health.openapi.yaml` trong `backend/src/health/health.controller.ts`
- [x] T022 [US1] Bật CORS theo `CORS_ORIGINS` trong `backend/src/main.ts`
- [x] T023 [US1] Chạy kịch bản 1, 2, 3, 6 trong `quickstart.md` và ghi kết quả vào `specs/001-monorepo-foundation/verification.md`

**Checkpoint**: US1 kiểm chứng độc lập được

---

## Phase 4: User Story 2 - Có dữ liệu giả để làm việc (P1)

**Goal**: Có cấu trúc người dùng, vai trò và lệnh nạp dữ liệu giả an toàn

**Independent Test**: Kịch bản 4, 5 trong `quickstart.md`

### Tests (viết trước, phải fail)

- [x] T024 [P] [US2] Viết test tích hợp với PostgreSQL thật: trên cơ sở dữ liệu trống có đúng 1 `ADMIN` và 1 `COURIER`; chạy 3 lần vẫn đúng 2 người, trong `backend/test/seed.e2e-spec.ts`
- [x] T025 [US2] Viết test seed từ chối chạy với `APP_ENV=production` và dữ liệu không đổi, trong `backend/test/seed.e2e-spec.ts`

### Implementation

- [x] T026 [US2] Viết seed dùng `upsert` theo `phone` và chặn production trong `backend/src/seed/seed.ts`, biên dịch cùng backend để chạy được trong image production
- [x] T027 [US2] Nối `make seed` vào lệnh seed trong container trong `Makefile`
- [x] T028 [US2] Thêm một migration thử có dữ liệu cũ, xác nhận khởi động lại áp dụng được mà dữ liệu còn, rồi bỏ migration thử; ghi kết quả vào `specs/001-monorepo-foundation/verification.md`
- [x] T029 [US2] Chạy kịch bản 4, 5 trong `quickstart.md` và ghi kết quả vào `specs/001-monorepo-foundation/verification.md`

**Checkpoint**: US1 và US2 hoạt động

---

## Phase 5: User Story 4 - Tổ chức lại repo (P2)

**Goal**: App hiện tại nằm trong cấu trúc mới, chạy trên Flutter đã chốt. Làm trước US3 vì US3 cần cấu trúc này.

**Independent Test**: Kịch bản 10 trong `quickstart.md`

Test của story này là bộ test sẵn có của app: phải pass trước khi đổi và sau khi đổi.

- [x] T030 [US4] Ghi kết quả test hiện tại làm mốc so sánh vào `specs/001-monorepo-foundation/verification.md`
- [x] T031 [US4] Chuyển `lib/`, `test/`, `android/`, `ios/`, `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `.metadata` vào `apps/mobile/` bằng `git mv`, gỡ thư mục `assets/` rỗng, dọn file không theo dõi còn sót ở `android/`, `ios/`, `build/`, `do_cung_viet.iml` và tạo lại `apps/mobile/android/local.properties`
- [x] T032 [US4] Nâng ràng buộc SDK và phụ thuộc trong `apps/mobile/pubspec.yaml` cho Flutter đã chốt, gỡ `hive_generator` và `build_runner` nếu xung đột, giữ nguyên các file `*.g.dart`
- [x] T033 [US4] Sửa lỗi phát sinh khi nâng và dọn hết warning để `flutter analyze --no-fatal-infos` thoát với mã 0 trong `apps/mobile/lib/`
- [x] T034 [US4] Tạo package `so_giao_hang_core` trong `packages/core/pubspec.yaml`
- [x] T035 [US4] Tạo `apps/admin` bằng `flutter create --platforms=web --project-name so_giao_hang_admin`, đổi tiêu đề trang thành Sổ Giao Hàng trong `apps/admin/web/index.html`
- [x] T036 [US4] Tạo pub workspace trong `pubspec.yaml` gốc gồm `apps/mobile`, `apps/admin`, `packages/core`, và thêm `resolution: workspace` vào từng gói
- [x] T037 [US4] Chạy test và build APK của `apps/mobile`, mở app trên máy ảo `Pixel_6`, ghi kết quả vào `specs/001-monorepo-foundation/verification.md`

**Checkpoint**: App cũ không đổi hành vi

---

## Phase 6: User Story 3 - Hai ứng dụng kết nối được backend (P2)

**Goal**: Cả hai ứng dụng hiện đúng trạng thái kết nối

**Independent Test**: Kịch bản 7, 8, 9 trong `quickstart.md`

### Tests (viết trước, phải fail)

- [ ] T038 [P] [US3] Viết test `HealthClient` với HTTP giả: 200 trả đã kết nối kèm phiên bản, 503 trả backend không khỏe, lỗi mạng và quá 5 giây trả mất kết nối, JSON hỏng không làm crash, trong `packages/core/test/health_client_test.dart`
- [ ] T039 [P] [US3] Viết widget test `ConnectionStatusView`: đang kiểm tra, đã kết nối có phiên bản, mất kết nối có thông báo tiếng Việt, bấm thử lại gọi kiểm tra lần nữa, trong `packages/core/test/connection_status_view_test.dart`
- [ ] T040 [P] [US3] Viết widget test trang chủ admin có hiện `ConnectionStatusView` trong `apps/admin/test/home_page_test.dart`
- [ ] T041 [P] [US3] Viết widget test mở được màn hình kiểm tra kết nối từ màn hình giao hàng trong `apps/mobile/test/connection_check_test.dart`
- [ ] T042 [P] [US3] Viết test `ApiConfig`: dùng địa chỉ mặc định khi không cấu hình, dùng địa chỉ được truyền vào, bỏ dấu `/` cuối, trong `packages/core/test/api_config_test.dart`

### Implementation

- [ ] T043 [US3] Viết `HealthClient` và kiểu kết quả trong `packages/core/lib/src/health_client.dart`, thời gian chờ 5 giây, xuất ra từ `packages/core/lib/so_giao_hang_core.dart`
- [ ] T044 [US3] Viết `ConnectionStatusView` trong `packages/core/lib/src/connection_status_view.dart`
- [ ] T045 [US3] Viết `ApiConfig` đọc `API_BASE_URL` từ `--dart-define` trong `packages/core/lib/src/api_config.dart`
- [ ] T046 [US3] Thay trang mẫu bằng trang chủ hiện trạng thái kết nối trong `apps/admin/lib/main.dart` và `apps/admin/lib/home_page.dart`
- [ ] T047 [US3] Thêm màn hình kiểm tra kết nối trong `apps/mobile/lib/presentation/screens/connection/connection_check_screen.dart` và nút mở ở phần đầu `apps/mobile/lib/presentation/screens/delivery/delivery_screen_v2.dart`
- [ ] T048 [US3] Bật `usesCleartextTraffic` chỉ cho bản debug trong `apps/mobile/android/app/src/debug/AndroidManifest.xml`
- [ ] T049 [US3] Chạy kịch bản 7, 8, 9 trong `quickstart.md`, đo thời gian theo SC-002 và SC-003, ghi vào `specs/001-monorepo-foundation/verification.md`

**Checkpoint**: Hệ thống nối thông từ ứng dụng đến cơ sở dữ liệu

---

## Phase 7: User Story 5 - Kiểm tra tự động (P3)

**Goal**: Một lệnh kiểm tra toàn repo, cùng quy trình trên GitHub Actions

**Independent Test**: Kịch bản 11, 12 trong `quickstart.md`

### Tests (viết trước, phải fail)

- [ ] T050 [US5] Viết `scripts/test-check.sh` tạm làm hỏng từng phần một (mobile, admin, core, backend) rồi xác nhận `make check` trả mã lỗi và nêu đúng phần bị lỗi, luôn khôi phục lại khi kết thúc

### Implementation

- [ ] T051 [US5] Thêm `make check` chạy `gitleaks`, `flutter analyze --no-fatal-infos`, test Dart, lint, bật profile `test` cho test backend rồi tắt, tổng kết phần nào lỗi, trong `Makefile`
- [ ] T052 [US5] Tạo `.gitleaks.toml` và chạy quét toàn bộ lịch sử git, không chỉ cây thư mục hiện tại
- [ ] T053 [US5] Tạo `.github/workflows/ci.yml` chạy cùng các bước với `make check`, có PostgreSQL cho test, dùng phiên bản trong `.tool-versions`
- [ ] T054 [US5] Chạy kịch bản 11, 12 trong `quickstart.md`, đo thời gian theo SC-006, ghi vào `specs/001-monorepo-foundation/verification.md`

---

## Phase 8: Polish

- [ ] T055 [P] Viết lại `README.md` với hướng dẫn cài và chạy từ đầu theo FR-015
- [ ] T056 [P] Cập nhật `MEMORY.md` theo cấu trúc mới và đường dẫn mới
- [ ] T057 Làm theo `README.md` trên bản clone sạch của repo, đo thời gian theo SC-001, ghi vào `specs/001-monorepo-foundation/verification.md`
- [ ] T058 Chạy toàn bộ `quickstart.md`, xác nhận 5 cổng chất lượng trong bộ quy chuẩn và trình chủ dự án duyệt

---

## Dependencies

- Setup -> Foundational -> US1 -> US2 -> US5 và Polish.
- US4 chỉ phụ thuộc T001, nên chạy song song được với Foundational, US1, US2.
- US3 cần US1 (có `/health`) và US4 (có `packages/core`, `apps/admin`).
- US5 cần đủ các phần để kiểm tra, nên làm sau US3.
- Trong mỗi story: test trước, thấy fail, rồi triển khai.

## Parallel Example

```text
Sau Foundational: T016, T017, T018 chạy song song.
US4 (T030-T037) chạy song song với US1, US2.
Trong US3: T038, T039, T040, T041 chạy song song.
```

## Implementation Strategy

1. **MVP**: Setup, Foundational, US1. Dừng lại kiểm chứng `/health`.
2. Thêm US2 để có dữ liệu giả.
3. Thêm US4 rồi US3 để nối thông hai ứng dụng.
4. Thêm US5 và Polish, trình duyệt rồi gộp vào `main`.
