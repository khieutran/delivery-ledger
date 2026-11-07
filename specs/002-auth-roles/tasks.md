# Tasks: Phase 1 - Đăng nhập, vai trò và hồ sơ nhân viên

**Input**: Tài liệu thiết kế trong `specs/002-auth-roles/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/auth.openapi.yaml, quickstart.md

**Tests**: Bắt buộc theo nguyên tắc II. Task test đứng trước task triển khai và phải được thấy fail trước khi làm tiếp. Test backend chạy qua backend đã biên dịch với PostgreSQL thật, bằng `backend/test/start-server.ts`, vì Jest 29 không nạp được NestJS 12.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Chạy song song được (khác file, không phụ thuộc task chưa xong)
- **[Story]**: User story trong spec.md

---

## Phase 1: Setup

- [x] T001 Thêm `flutter_secure_storage` 11.2.0 vào `packages/core/pubspec.yaml`, chạy `flutter pub get` ở gốc, xác nhận `make check` vẫn pass, `apps/mobile` build APK debug được và `apps/admin` build web được
- [x] T002 [P] Tạo tiện ích test đăng nhập và dọn dữ liệu giữa các test trong `backend/test/support/api.ts`, chạy tuần tự vì dùng chung cơ sở dữ liệu test

---

## Phase 2: Foundational

**Purpose**: Dữ liệu, băm mật khẩu, phiên, định dạng lỗi, guard mặc định từ chối và lớp gọi API. Chặn mọi story.

### Tests (viết trước, phải fail)

- [x] T003 Viết test ràng buộc bảng: `token_hash` duy nhất, `failed_login_count` không âm, khóa ngoại phiên, trong `backend/test/auth-schema.e2e-spec.ts`
- [x] T004 [P] Viết test băm mật khẩu: đúng khớp, sai không khớp, hai lần băm khác nhau, chuỗi hỏng trả không khớp chứ không ném lỗi, trong `backend/src/auth/password.spec.ts`
- [x] T005 [P] Viết test `validatePassword` theo FR-021, `normalizePhone` theo edge case, và `generateTemporaryPassword` đủ 12 ký tự, không trùng giữa các lần, đạt `validatePassword`, trong `backend/src/auth/validation.spec.ts`
- [x] T006 [P] Viết test `SessionService` trên code đã biên dịch với PostgreSQL thật: mã trả về không được lưu nguyên dạng, tra cứu đúng, hết hạn 12 giờ với `ADMIN_WEB` và 30 ngày với `COURIER_APP`, thu hồi một phiên, thu hồi mọi phiên trừ một phiên, trong `backend/test/session-service.e2e-spec.ts`
- [x] T007 [P] Viết test `SecurityLogService`: ghi đúng loại, người thực hiện, người bị tác động; bản ghi không có trường chứa mật khẩu hay mã phiên, trong `backend/test/security-log.e2e-spec.ts`
- [x] T008 [P] Viết test định dạng lỗi: route lạ trả `{code, message}`, lỗi nội bộ không lộ chi tiết, `/health` khi lỗi vẫn đúng hợp đồng Phase 0, trong `backend/test/error-format.e2e-spec.ts`
- [x] T009 Viết test guard trên code đã biên dịch: handler không khai báo trả 403; `@Public` cho qua; `@Authenticated` cần phiên; `@Roles` đúng và sai vai trò; `/health` vẫn công khai; mã giả và mã hỏng trả 401, trong `backend/src/auth/auth.guard.spec.ts`
- [x] T010 [P] Viết test `HttpApiClient` với HTTP giả: gắn `Authorization`, giải mã lỗi `{code, message}`, lỗi mạng và quá 5 giây thành lỗi kết nối riêng, 401 gọi `onUnauthorized`, trong `packages/core/test/api_client_test.dart`
- [x] T011 [P] Viết test `SessionController` với `SessionStore` và API giả: khởi động có và không có phiên, đăng nhập, đăng xuất, 401 khi kiểm tra thì về chưa đăng nhập, lỗi mạng thì giữ phiên, kiểm tra lại khi `refresh`, phiên hết hạn có lý do để hiện lời giải thích, trong `packages/core/test/session_controller_test.dart`
- [x] T012 [P] Viết test `SecureSessionStore` bằng giá trị giả của `flutter_secure_storage`: lưu, đọc, xóa, chưa có dữ liệu trả rỗng, trong `packages/core/test/session_store_test.dart`

### Implementation

- [x] T013 Thêm trường `users`, bảng `sessions`, `security_events` và enum theo `data-model.md` vào `backend/prisma/schema.prisma`, tạo migration trong `backend/prisma/migrations/` có `CHECK` cho `failed_login_count`; `make test-backend` phải pass
- [x] T014 Viết `hashPassword` và `verifyPassword` bằng `scrypt` theo `research.md` trong `backend/src/auth/password.ts`
- [x] T015 Viết `validatePassword`, `normalizePhone` và `generateTemporaryPassword` (12 ký tự, nguồn ngẫu nhiên mật mã, tránh ký tự dễ nhầm) trong `backend/src/auth/validation.ts`
- [x] T016 Viết `SessionService` tạo mã, lưu SHA-256, tra cứu theo thời hạn từng ứng dụng, cập nhật `last_used_at`, thu hồi một phiên và mọi phiên của người dùng, trong `backend/src/auth/session.service.ts`
- [x] T017 Viết `SecurityLogService` ghi sự kiện theo `data-model.md` trong `backend/src/security-log/security-log.service.ts`
- [x] T018 Viết bộ lọc lỗi trả `{code, message}` tiếng Việt, không lộ chi tiết nội bộ, đăng ký toàn cục, trong `backend/src/common/api-exception.filter.ts`; `/health` vẫn giữ đúng hợp đồng Phase 0
- [x] T019 Viết decorator `@Public`, `@Authenticated`, `@Roles`, `@AllowTemporaryPassword` trong `backend/src/auth/decorators.ts`
- [x] T020 Viết `AuthGuard` đăng ký qua `APP_GUARD`, thiếu khai báo thì từ chối, gắn người dùng vào yêu cầu, trong `backend/src/auth/auth.guard.ts`; khai báo `@Public` cho `backend/src/health/health.controller.ts`
- [x] T021 Viết `ApiClient`, `HttpApiClient`, các lỗi `ApiException` và `ConnectionException` trong `packages/core/lib/src/api_client.dart`
- [x] T022 Viết `SessionStore` và `SecureSessionStore` trong `packages/core/lib/src/session_store.dart`
- [x] T023 Viết `SessionController` là `ChangeNotifier` với trạng thái `unknown`, `signedOut`, `mustChangePassword`, `signedIn` trong `packages/core/lib/src/session_controller.dart`, xuất ra từ `packages/core/lib/so_giao_hang_core.dart`

**Checkpoint**: Nền tảng sẵn sàng

---

## Phase 3: User Story 1 - Đăng nhập vào đúng ứng dụng (P1)

**Goal**: Hai ứng dụng có đăng nhập, giữ phiên, đăng xuất

**Independent Test**: Kịch bản 1 đến 7 trong `quickstart.md`

### Tests (viết trước, phải fail)

- [x] T024 [US1] Viết test `POST /auth/login`: đúng trả token và hồ sơ khớp hợp đồng, không có `password_hash` trong phản hồi; sai mật khẩu, số không tồn tại, tài khoản khóa trả phản hồi giống hệt nhau; sai ứng dụng trả `WRONG_APP` chỉ khi mật khẩu đúng; số có dấu cách vẫn đăng nhập được; nhật ký có `LOGIN_SUCCESS`, `LOGIN_FAILURE`, trong `backend/test/auth-login.e2e-spec.ts`
- [x] T025 [US1] Viết test tạm khóa: sai 5 lần thì lần đúng vẫn bị từ chối; hết 15 phút đăng nhập được (chỉnh `locked_until` trong test); đăng nhập đúng xóa bộ đếm, trong `backend/test/auth-lockout.e2e-spec.ts`
- [x] T026 [US1] Viết test đăng xuất và phiên: mã cũ trả 401 sau đăng xuất; phiên quá hạn trả 401 với cả hai ứng dụng; hoạt động làm dài thời hạn, trong `backend/test/auth-session.e2e-spec.ts`
- [x] T027 [US1] Viết test `GET /me`: trả đúng hồ sơ khớp hợp đồng, không có dữ liệu băm, chưa đăng nhập trả 401, trong `backend/test/me-profile.e2e-spec.ts`
- [x] T028 [P] [US1] Viết widget test `LoginScreen`: kiểm tra ô trống, hiện lỗi từ backend, phân biệt lỗi kết nối, khóa nút khi đang gửi, hiện lời giải thích khi phiên hết hạn, trong `packages/core/test/login_screen_test.dart`
- [x] T029 [P] [US1] Viết widget test cổng đăng nhập admin: chưa đăng nhập chỉ thấy đăng nhập, đã đăng nhập thấy tên và nút đăng xuất, trong `apps/admin/test/auth_gate_test.dart`
- [x] T030 [P] [US1] Viết widget test cổng đăng nhập mobile: chưa đăng nhập không dựng `HomeScreen`, đã đăng nhập dựng `HomeScreen`, trong `apps/mobile/test/auth_gate_test.dart`
- [x] T031 [US1] Viết test seed trong `backend/test/seed.e2e-spec.ts`: 2 tài khoản đăng nhập được bằng mật khẩu mẫu, chạy lại không ghi đè mật khẩu đã đổi

### Implementation

- [x] T032 [US1] Viết `AuthService.login` theo `research.md`, chạy băm giả khi không có tài khoản, tăng bộ đếm sai bằng một lệnh nguyên tử, ghi nhật ký, trong `backend/src/auth/auth.service.ts`
- [x] T033 [US1] Viết `AuthController` backend cho `POST /auth/login` với `@Public` và `POST /auth/logout` với `@Authenticated`, cùng `AuthModule` trong `backend/src/auth/`, kiểm tra dữ liệu đầu vào theo hợp đồng
- [x] T034 [US1] Viết `MeController` với `GET /me` và `@Authenticated` trong `backend/src/me/`
- [x] T035 [US1] Viết `LoginScreen` tiếng Việt trong `packages/core/lib/src/login_screen.dart`
- [x] T036 [US1] Thêm cổng đăng nhập và nút đăng xuất cho admin trong `apps/admin/lib/main.dart`, `apps/admin/lib/auth_gate.dart` và `apps/admin/lib/home_page.dart`, giữ `ConnectionStatusView`, `app` là `ADMIN_WEB`
- [x] T037 [US1] Thêm cổng đăng nhập trong `apps/mobile/lib/presentation/screens/auth/auth_gate.dart`, nối vào `apps/mobile/lib/main.dart` sau splash, `app` là `COURIER_APP`
- [x] T038 [US1] Cập nhật seed đặt mật khẩu mẫu theo `research.md` trong `backend/src/seed/seed.ts`
- [x] T039 [US1] Chạy kịch bản 1 đến 7 trong `quickstart.md`, ghi vào `specs/002-auth-roles/verification.md`

**Checkpoint**: US1 kiểm chứng độc lập được

---

## Phase 4: User Story 2 - Phân quyền theo vai trò (P1)

**Goal**: Backend mặc định từ chối

**Independent Test**: Kịch bản 8 trong `quickstart.md`

### Tests (viết trước, phải fail)

- [x] T040 [US2] Viết test chạy `dist` trong tiến trình con, dùng `DiscoveryService` quét mọi route đã đăng ký và khẳng định mỗi handler có đúng một khai báo quyền, chỉ `/health` và `/auth/login` là công khai, trong `backend/test/route-permissions.e2e-spec.ts`
- [x] T041 [US2] Viết test bảng quyền đủ mọi ô của FR-010 cho chưa đăng nhập, nhân viên, quản lý, trong `backend/test/permission-matrix.e2e-spec.ts`; các route `/staff` chưa có thì đánh dấu để bổ sung ở T059, không dùng `skip`
- [x] T042 [P] [US2] Viết test CORS cho header `Authorization` và các phương thức `PATCH`, `POST` từ `http://localhost:8090` trong `backend/test/cors.e2e-spec.ts`

### Implementation

- [x] T043 [US2] Bật CORS theo T042 trong `backend/src/main.ts`
- [x] T044 [US2] Chạy kịch bản 8 phần đã có bằng `curl`, ghi vào `specs/002-auth-roles/verification.md`

---

## Phase 5: User Story 4 - Hồ sơ và đổi mật khẩu (P2)

**Goal**: Xem hồ sơ, đổi mật khẩu, bắt buộc đổi mật khẩu tạm. Làm trước US3 vì US3 tạo mật khẩu tạm.

**Independent Test**: Phần đổi mật khẩu trong kịch bản 9 của `quickstart.md`

### Tests (viết trước, phải fail)

- [ ] T045 [US4] Viết test `POST /me/password`: sai mật khẩu hiện tại, mật khẩu yếu, trùng cũ, trùng số điện thoại; thành công thu hồi phiên khác nhưng giữ phiên hiện tại, xóa cờ mật khẩu tạm, ghi nhật ký `PASSWORD_CHANGED`, trong `backend/test/me.e2e-spec.ts`
- [ ] T046 [US4] Viết test mật khẩu tạm: chỉ `/me`, `/me/password`, `/auth/logout` được dùng, chức năng khác trả `PASSWORD_CHANGE_REQUIRED`, trong `backend/test/temporary-password.e2e-spec.ts`
- [ ] T047 [P] [US4] Viết widget test `ChangePasswordScreen` và `ProfileView` trong `packages/core/test/auth/change_password_screen_test.dart` và `packages/core/test/auth/profile_view_test.dart`
- [ ] T048 [P] [US4] Viết widget test cổng đăng nhập chuyển sang đổi mật khẩu khi `mustChangePassword` trong `apps/admin/test/features/auth/presentation/widgets/auth_gate_test.dart` và `apps/mobile/test/features/auth/presentation/widgets/auth_gate_test.dart`
- [ ] T049 [P] [US4] Viết widget test mở hồ sơ từ màn hình giao hàng trong `apps/mobile/test/profile_entry_test.dart`

### Implementation

- [ ] T050 [US4] Thêm `@AllowTemporaryPassword` và kiểm tra trong guard, cho `/auth/logout`, `/me`, `/me/password`, trong `backend/src/auth/auth.guard.ts`
- [ ] T051 [US4] Thêm `POST /me/password` vào `MeController` và viết `MeService` trong `backend/src/users/`, ghi nhật ký `PASSWORD_CHANGED`
- [ ] T052 [US4] Viết `ChangePasswordScreen` và `ProfileView` trong `packages/core/lib/src/auth/`
- [ ] T053 [US4] Nối đổi mật khẩu bắt buộc và hồ sơ vào `apps/admin/lib/features/auth/presentation/widgets/auth_gate.dart`, `apps/admin/lib/features/home/presentation/screens/home_page.dart`, `apps/mobile/lib/features/auth/presentation/widgets/auth_gate.dart`, và thêm nút hồ sơ ở phần đầu `apps/mobile/lib/presentation/screens/delivery/delivery_screen_v2.dart`

---

## Phase 6: User Story 3 - Quản lý tài khoản nhân viên (P2)

**Goal**: Quản lý tài khoản trên web, khóa có tác dụng ngay trên app

**Independent Test**: Kịch bản 9 đến 12 trong `quickstart.md`

### Tests (viết trước, phải fail)

- [ ] T054 [US3] Viết test `/staff`: danh sách chỉ có nhân viên giao và không lộ dữ liệu băm; tạo trả mật khẩu tạm một lần; trùng số khi tạo và khi sửa đều trả `PHONE_TAKEN`; sửa thành công; id quản lý trả 404, trong `backend/test/staff.e2e-spec.ts`
- [ ] T055 [US3] Viết test khóa, mở khóa, đặt lại: thu hồi phiên ngay, đăng nhập bị từ chối, mở khóa xóa bộ đếm, mật khẩu tạm mới dùng được, nhật ký được ghi, trong `backend/test/staff-actions.e2e-spec.ts`
- [ ] T056 [P] [US3] Viết widget test trang nhân viên: danh sách, tạo và hiện mật khẩu tạm một lần, lỗi trùng số, xác nhận trước khi khóa, trong `apps/admin/test/features/staff/presentation/screens/staff_page_test.dart`
- [ ] T057 [P] [US3] Viết test `SessionWatcher`: gọi `refresh` khi quay lại app và mỗi 60 giây, dừng khi bị hủy, trong `packages/core/test/auth/session_watcher_test.dart`
- [ ] T058 [P] [US3] Viết test lệnh đặt lại mật khẩu quản lý: chỉ nhận tài khoản quản lý, in mật khẩu tạm, thu hồi phiên, trong `backend/test/reset-admin-password.e2e-spec.ts`

### Implementation

- [ ] T059 [US3] Viết `StaffController` trong `staff.controller.ts`, `StaffService` theo hợp đồng, chỉ tác động tài khoản `COURIER`, trong `backend/src/users/`; bổ sung các ô `/staff` vào `backend/test/permission-matrix.e2e-spec.ts`
- [ ] T060 [US3] Viết trang nhân viên trong `apps/admin/lib/features/staff/presentation/screens/staff_page.dart` và nối vào `apps/admin/lib/features/home/presentation/screens/home_page.dart`
- [ ] T061 [US3] Viết `SessionWatcher` trong `packages/core/lib/src/auth/session_watcher.dart` và dùng ở cổng đăng nhập của cả hai ứng dụng
- [ ] T062 [US3] Viết `backend/src/cli/reset-admin-password.ts` và `make reset-admin-password` trong `Makefile`
- [ ] T063 [US3] Chạy kịch bản 9 đến 14 trong `quickstart.md`, đo SC-004, SC-006, ghi vào `specs/002-auth-roles/verification.md`

---

## Phase 7: Polish

- [ ] T064 Bổ sung vào `scripts/test-startup.sh` một kiểm tra `/health` vẫn công khai và `/me` trả 401 khi chạy bằng Docker
- [ ] T065 [P] Cập nhật `README.md` và `MEMORY.md`: tài khoản mẫu, đăng nhập, quản lý nhân viên, lệnh đặt lại mật khẩu
- [ ] T066 Chạy kịch bản 15: tìm mật khẩu mẫu và mật khẩu tạm trong dump cơ sở dữ liệu và log backend, ghi vào `specs/002-auth-roles/verification.md`
- [ ] T067 Chạy `make check`, `bash scripts/test-startup.sh`, `bash scripts/test-check.sh`, toàn bộ `quickstart.md` của Phase 1 và kịch bản 7, 8, 9 của Phase 0
- [ ] T068 Đối chiếu 5 cổng chất lượng và trình chủ dự án duyệt

---

## Dependencies

- Setup -> Foundational -> US1 -> US2 -> US4 -> US3 -> Polish.
- US2 sau US1 vì cần đăng nhập để kiểm tra vai trò.
- US4 trước US3 vì US3 sinh mật khẩu tạm, mà luồng bắt buộc đổi nằm ở US4.
- Trong mỗi story: test trước, thấy fail, rồi triển khai.

## Parallel Example

```text
Foundational: T004, T005, T006, T007, T008, T010, T011, T012 chạy song song.
US1: T028, T029, T030 chạy song song.
US3: T056, T057, T058 chạy song song.
```

## Implementation Strategy

1. **MVP**: Setup, Foundational, US1, US2. Dừng lại kiểm tra đăng nhập và phân quyền.
2. Thêm US4 rồi US3 để có quản lý nhân viên hoàn chỉnh.
3. Polish, trình duyệt, gộp vào `main`.
