# Tasks: Lịch làm việc theo tuần

**Input**: Design documents from `specs/014-work-schedule/` (plan.md, spec.md, research.md, data-model.md, contracts/, quickstart.md, mock/lich-lam-viec.html)

**Tests**: TDD bắt buộc (constitution II). Mỗi story viết test trước, chạy thấy đỏ rồi mới viết code. Test ngày giờ chạy cả với `TZ=UTC`.

**Organization**: theo user story: US1 nhân viên đăng ký, US2 quản lý xem và sửa, US3 chặn chia đơn theo lịch, US4 nhắc và thông báo.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: chạy song song được (khác file, không phụ thuộc task chưa xong).
- **[Story]**: US1–US4.

---

## Phase 1: Setup

- [X] T001 Ghi trạng thái trước khi sửa vào `specs/014-work-schedule/verification.md`: nhánh `014-work-schedule` tách từ `013-company-info`, `make check` đạt 6 phần.

---

## Phase 2: Foundational (chặn mọi story)

- [X] T002 Test e2e `backend/test/schedule-schema.e2e-spec.ts`: có bảng `work_weeks`, `work_days`, `work_day_changes`, `schedule_reminders`; CHECK `week_start` là thứ Hai; CHECK ghi chú ≤ 200 ký tự; enum `notification_kind` có `SCHEDULE_REMINDER`, `SCHEDULE_CHANGED`; xóa user thì xóa lịch.
- [X] T003 Unit test `backend/src/schedules/week.spec.ts` (chạy cả `TZ=UTC`):
  - `weekStartOf(day)`: thứ Hai của tuần (ngày Chủ nhật thuộc tuần trước nó);
  - `todayVn(now)`, `weeksForCourier(now)` (tuần này, tuần kế tiếp);
  - `lockedAt(day)` = `(day − 1) 12:00` giờ VN tính ra UTC; `isLocked(day, now)` đúng ở 11:59 và 12:00;
  - `shiftOf(ceremonyTime)`: "08:30" → MORNING, "11:59" → MORNING, "12:00" → AFTERNOON, "18:30" → AFTERNOON, null → DAY;
  - `covers(day, shift)`: DAY cần ít nhất một ca.
- [X] T004 Migration `backend/prisma/migrations/<ts>_014_work_schedule/migration.sql` và `backend/prisma/schema.prisma` theo `data-model.md`; T002 xanh.
- [X] T005 Hàm thuần `backend/src/schedules/week.ts`; T003 xanh.
- [X] T006 Module `backend/src/schedules/schedules.module.ts` (export `SchedulesService`) đăng ký trong `backend/src/app.module.ts`; `ScheduleClock` (`backend/src/schedules/schedule-clock.ts`) đọc `SCHEDULE_FAKE_NOW`, kiểm trong `backend/src/config/env.validation.ts` (từ chối khi `APP_ENV=production`, có unit test trong `env.validation.spec.ts`); thêm `work_*`, `schedule_reminders` vào bộ xóa dữ liệu test `backend/test/support/api.ts`.

**Checkpoint**: schema và hàm giờ sẵn sàng.

---

## Phase 3: User Story 1 - Nhân viên đăng ký lịch (Priority: P1) 🎯 MVP

**Goal**: nhân viên đăng ký ca sáng, ca chiều cho tuần này và tuần kế tiếp, kèm ghi chú; ngày khóa lúc 12:00 hôm trước; không bỏ được ca đang có đơn; xem được khi mất mạng.

**Independent Test**: kịch bản kiểm thử độc lập của US1 trong spec.

### Tests ⚠️

- [X] T007 [P] [US1] Test e2e `backend/test/schedules.e2e-spec.ts` (phần nhân viên), máy chủ test chạy với `SCHEDULE_FAKE_NOW` cố định (research R12):
  - `GET /me/schedule` mặc định tuần kế tiếp, đủ 7 ngày, `submittedAt: null`; tuần khác hai tuần cho phép: 400 `WEEK_OUT_OF_RANGE`;
  - `PUT` lưu ca và ghi chú, đặt `submittedAt`, ghi `work_day_changes` chỉ cho ngày đổi; gửi không ca nào là "nghỉ cả tuần" (`submittedAt` có, 7 ngày trống);
  - `version` đổi sau mỗi lần lưu; `PUT` với `baseVersion` cũ (quản lý vừa sửa bằng `PUT /schedules/...` hoặc SQL): 409 `SCHEDULE_STALE`, không ghi gì (research R13);
  - đổi ngày đã khóa: 409 `DAY_LOCKED`; gửi lại đúng giá trị cũ của ngày khóa thì không lỗi;
  - bỏ ca đang có đơn (đơn ASSIGNED của chính nhân viên): 409 `SHIFT_HAS_ORDERS` kèm mã đơn; đơn không giờ chặn khi bỏ ca cuối cùng;
  - `orders` của từng ngày đúng mã đơn đang giữ theo ca; ghi chú 201 ký tự: 400.
- [X] T008 [P] [US1] Thêm `GET/PUT /me/schedule` vào `backend/test/permission-matrix.e2e-spec.ts` (ADMIN 403, COURIER ✓, chưa đăng nhập 401).
- [X] T009 [P] [US1] Test app nhân viên:
  - `apps/mobile/test/features/schedule/data/schedule_models_test.dart`: `WeekSchedule.fromJson` đúng JSON của `contracts/api.md` (ngày, ca, `locked`, `lockedAt`, `orders`).
  - `schedule_cache_test.dart`: lưu, đọc theo tuần kèm giờ tải; xóa khi đăng xuất.
  - `presentation/controllers/schedule_controller_test.dart`: tải, đổi ca, chặn đổi ngày khóa và ca có đơn (không gọi máy chủ), "Chọn cả tuần"/"Nghỉ cả tuần" chỉ đổi ngày chưa khóa và không bỏ ca có đơn, gửi kèm `baseVersion`, lỗi `DAY_LOCKED`/`SHIFT_HAS_ORDERS` từ máy chủ, lỗi `SCHEDULE_STALE` thì tải lại và báo "Quản lý vừa sửa lịch, xem lại rồi gửi", mất mạng dùng bản lưu, gửi khi mất mạng báo cần mạng.
  - `presentation/screens/schedule_screen_test.dart`: hai tab tuần, ô ca, ngày khóa, chấm có đơn, nút Gửi; `info-offline`; màn 320 điểm, chữ 1,5 lần không tràn (chạy với `TZ=UTC`).
  - `apps/mobile/test/features/more/presentation/screens/more_page_test.dart`: `more-schedule` đứng đầu khối tra cứu, mở màn lịch.

### Implementation

- [X] T010 [US1] Backend: `backend/src/schedules/dto/schedule.dto.ts`, `schedules.service.ts` (đọc tuần kèm `version`, lưu tuần của nhân viên chỉ các ngày đổi, kiểm `baseVersion`, kiểm khóa, kiểm ca có đơn, ghi lịch sử), `courier-schedule.controller.ts`; T007, T008 xanh.
- [X] T011 [US1] App nhân viên: `apps/mobile/lib/features/schedule/` (data/schedule_models.dart, schedule_repository.dart, schedule_cache.dart; presentation/controllers/schedule_controller.dart, screens/schedule_screen.dart); mục `more-schedule` trong `features/more/presentation/screens/more_page.dart`; box `schedule_cache` trong `apps/mobile/lib/main.dart`, đăng xuất xóa; T009 xanh.
- [X] T012 [US1] Chạy quickstart mục 1 trên máy ảo (cả tắt mạng); đo thời gian đăng ký một tuần (SC-001, dưới 1 phút). Ghi `verification.md`.

**Checkpoint**: nhân viên đăng ký được lịch.

---

## Phase 4: User Story 2 - Quản lý xem và sửa lịch (Priority: P1)

**Goal**: quản lý xem lịch theo tuần, bấm ngày thấy tên người làm từng ca, người nghỉ, người chưa đăng ký; sửa mọi lúc; điền nhanh.

**Independent Test**: kịch bản kiểm thử độc lập của US2 trong spec.

### Tests ⚠️

- [X] T013 [P] [US2] Bổ sung `backend/test/schedules.e2e-spec.ts` (phần quản lý):
  - `GET /schedules` đủ nhân viên đang hoạt động (không có người bị khóa), `submittedAt` null cho người chưa đăng ký, `totals` đúng số người mỗi ca;
  - `PUT /schedules/:userId/days/:date` sửa được ngày đã khóa với nhân viên, ghi người sửa, tạo `work_weeks` nếu chưa có; bỏ ca đang có đơn: 409 `SHIFT_HAS_ORDERS`; userId không phải nhân viên: 404;
  - `POST /schedules/:userId/fill` bật hai ca 7 ngày, giữ ghi chú.
- [X] T014 [P] [US2] Thêm `/schedules…` vào `backend/test/permission-matrix.e2e-spec.ts`.
- [X] T015 [P] [US2] Test trang quản lý:
  - `apps/admin/test/features/schedule/data/schedule_repository_test.dart`: JSON thật của `GET /schedules`; sửa ngày, điền nhanh gọi đúng route.
  - `presentation/screens/schedule_page_test.dart`: hàng 7 ngày có số người (0 tô đỏ), dòng người chưa đăng ký; bấm ngày hiện tên người ca sáng, ca chiều kèm ghi chú và nhãn có đơn, người nghỉ, người chưa đăng ký; sửa ca lưu ngay; lỗi `SHIFT_HAS_ORDERS` hiện dưới bảng; link "Điền nhanh"; không tràn ở 1280×800 (cả chữ 1,5 lần).
  - `apps/admin/test/app/app_test.dart`: thanh trái có "Lịch làm việc" sau "Thông báo".

### Implementation

- [X] T016 [US2] Backend: `backend/src/schedules/schedules.controller.ts` và phần quản lý trong `schedules.service.ts`; T013, T014 xanh.
- [X] T017 [US2] Trang quản lý: `apps/admin/lib/features/schedule/data/schedule_repository.dart`, `presentation/screens/schedule_page.dart`, mục mới trong `apps/admin/lib/app/app.dart`; T015 xanh.
- [X] T018 [US2] Seed: `backend/src/seed/seed.ts` tạo lịch giả tuần này và tuần sau cho các nhân viên giả, chừa một người chưa đăng ký; cập nhật `backend/test/seed.e2e-spec.ts`.
- [X] T019 [US2] Chạy quickstart mục 2 (bước 1, 2, 4, 5) trên trang quản lý bản release; ghi `verification.md`.

**Checkpoint**: quản lý thấy và sửa được lịch.

---

## Phase 5: User Story 3 - Chặn chia đơn theo lịch (Priority: P1)

**Goal**: chia, chia lại, đổi ngày giờ đơn đang giữ bị chặn khi lệch lịch; hộp chia đơn hiện nhãn lịch và làm mờ người không chọn được.

**Independent Test**: kịch bản kiểm thử độc lập của US3 trong spec.

### Tests ⚠️

- [ ] T020 [US3] Helper `backend/test/support/schedules.ts` `giveFullSchedule(userId, fromDate, toDate)` ghi `work_weeks` và `work_days` đủ hai ca; thêm lời gọi trước khi chia đơn trong các e2e đang chia: `assignment`, `completed-lock`, `courier-catalog`, `courier-reject`, `courier-orders`, `orders-assigned`, `order-standard-items`, `route-permissions`, `routes`, `runs-reassign`, `runs`, `permission-matrix` (`backend/test/*.e2e-spec.ts`).
- [ ] T021 [P] [US3] Test e2e `backend/test/schedule-assignment.e2e-spec.ts`:
  - `POST /orders/assign` cho người thiếu ca: 409 `SCHEDULE_CONFLICT` kèm `conflicts` (mã đơn, ngày, ca), không đơn nào bị chia; người chưa đăng ký tuần đó cũng 409; đủ lịch thì chia được;
  - chia lại đơn đang giữ sang người thiếu ca: 409, đơn giữ nguyên người cũ;
  - `PATCH /orders/:id` đơn đang giữ đổi giờ từ 08:30 sang 15:00 khi người giữ chỉ có ca sáng: 409; đơn chưa chia đổi giờ thoải mái;
  - đơn không giờ: chỉ cần một ca trong ngày;
  - `GET /orders/assignees?orderIds=…`: `schedule.state` OK / MISSING (kèm `missing`) / UNREGISTERED; không truyền `orderIds` thì `schedule: null`.
- [ ] T022 [P] [US3] Test trang quản lý:
  - `apps/admin/test/features/orders/data/assignment_repository_test.dart` (mới hoặc bổ sung): đọc `schedule` từ JSON thật; lỗi `SCHEDULE_CONFLICT` thành lỗi có danh sách đơn.
  - `presentation/widgets/assign_dialog_test.dart`: nhãn Có lịch / Thiếu lịch / Chưa đăng ký tuần này kèm lý do; người có lịch đứng đầu; người khác không chọn được; nhận `SCHEDULE_CONFLICT` thì báo và tải lại.
  - `order_form_page_test.dart`: lưu đơn đổi giờ bị `SCHEDULE_CONFLICT` thì hiện lỗi, không đóng form.

### Implementation

- [ ] T023 [US3] Backend: `SchedulesService.conflicts(...)` và `assigneeLabels(...)`; gọi trong `backend/src/orders/assignment.service.ts` (`assign`, `assignees`), `backend/src/orders/orders.service.ts` (`update`); tham số `orderIds` trong `backend/src/orders/orders.controller.ts` và dto; `OrdersModule` import `SchedulesModule`; T020, T021 xanh, các e2e cũ vẫn xanh.
- [ ] T024 [US3] Trang quản lý: `apps/admin/lib/features/orders/data/assignment_repository.dart`, `presentation/widgets/assign_dialog.dart`, xử lý lỗi trong `presentation/screens/order_form_page.dart`; T022 xanh.
- [ ] T025 [US3] Chạy quickstart mục 3 trên trang quản lý bản release; ghi `verification.md`.

**Checkpoint**: không chia được đơn lệch lịch.

---

## Phase 6: User Story 4 - Nhắc và thông báo (Priority: P2)

**Goal**: nhắc 08:00 Chủ nhật cho người chưa gửi lịch tuần kế tiếp, không trùng; báo nhân viên khi quản lý sửa lịch; bấm thông báo mở đúng tuần.

**Independent Test**: kịch bản kiểm thử độc lập của US4 trong spec.

### Tests ⚠️

- [ ] T026 [P] [US4] Unit test `backend/src/notifications/messages.spec.ts`: tin `SCHEDULE_REMINDER` và `SCHEDULE_CHANGED` (tiêu đề, nội dung, `data.route = schedule?week=<thứ Hai>`).
- [ ] T027 [P] [US4] Test e2e `backend/test/schedule-reminder.e2e-spec.ts` (mỗi trường hợp bật máy chủ test với `SCHEDULE_FAKE_NOW` khác nhau):
  - Chủ nhật 07:59: không nhắc; 08:00: nhắc đúng nhân viên đang hoạt động chưa gửi lịch tuần kế tiếp (không nhắc người đã gửi, người bị khóa, quản lý);
  - dừng rồi bật lại máy chủ cùng mốc 08:05: không thêm thông báo; 12:00 trở đi: không nhắc; thứ Hai: không nhắc.
- [ ] T028 [P] [US4] Bổ sung `backend/test/schedules.e2e-spec.ts`: quản lý sửa ngày hoặc điền nhanh xếp một `SCHEDULE_CHANGED` cho nhân viên; nhân viên tự gửi thì không; sửa mà không đổi gì thì không.
- [ ] T029 [P] [US4] Test app nhân viên:
  - `apps/mobile/test/features/push/push_service_test.dart`: nhận `schedule?week=YYYY-MM-DD`, bỏ route lạ.
  - `apps/mobile/test/app/home_shell_test.dart`: route `schedule?week=…` mở thẳng màn lịch đúng tuần.

### Implementation

- [ ] T030 [US4] Backend: tin mới trong `backend/src/notifications/messages.ts`; `backend/src/schedules/schedule-reminder.service.ts` (mỗi phút, chống trùng bằng `schedule_reminders`); thông báo khi quản lý sửa trong `schedules.service.ts`; T026–T028 xanh.
- [ ] T031 [US4] App nhân viên: route mới trong `apps/mobile/lib/features/push/push_service.dart` và `apps/mobile/lib/app/home_shell.dart`; T029 xanh.
- [ ] T032 [US4] Chạy quickstart mục 2.3 và 4 trên máy ảo: quản lý sửa lịch bot, ghi giờ lưu và giờ thông báo tới máy (SC-004 ≤ 1 phút), bấm mở đúng tuần. Ghi `verification.md`.

**Checkpoint**: đủ bốn story.

---

## Phase 7: Polish & Cross-Cutting

- [ ] T033 [P] Rà toàn bộ: test backend, trang quản lý, app nhân viên với `TZ=UTC`; `grep` không có tên, số điện thoại thật trong seed, test, ảnh chụp.
- [ ] T034 [P] Tài liệu: `README.md` (lịch làm việc, quy tắc khóa, chặn chia đơn, điền nhanh), `docs/master-plan.md` (Phase 8 xong).
- [ ] T035 Hoàn tất: `make check` đạt 6 phần; đi hết quickstart; hoàn thiện `specs/014-work-schedule/verification.md` (SC-001…SC-006, ảnh trong `screens/`, đối chiếu bản mẫu); nêu rõ giao diện đổi: hộp chia đơn có nhãn lịch, người không có lịch bị làm mờ; tab Khác thêm "Lịch làm việc".

---

## Dependencies & Execution Order

- **Setup (T001)** → **Foundational (T002–T006)**: chặn mọi story (schema, hàm giờ).
- **US1 (T007–T012)**: cần Foundational. Có phần kiểm "ca có đơn", dùng đơn chia bằng SQL trong test (chưa cần US3).
- **US2 (T013–T019)**: cần Foundational; dùng chung `schedules.service.ts` với US1 nên làm sau US1.
- **US3 (T020–T025)**: cần dữ liệu lịch (US1 hoặc US2). T020 phải xong trước T023 để các e2e cũ không gãy khi bật chặn.
- **US4 (T026–T032)**: cần US2 (thông báo khi quản lý sửa) và Foundational (bộ nhắc).
- **Polish (T033–T035)**: sau cùng.

Trong mỗi story: test → thấy đỏ → code → xanh → kiểm trên máy thật.

`backend/test/permission-matrix.e2e-spec.ts` được T008, T014, T020 cùng sửa: làm lần lượt theo thứ tự story, không song song.

## Parallel Example

```text
US1: T007 (e2e backend), T008 (phân quyền), T009 (test app) viết song song; rồi T010 → T011.
US3: T021 (e2e) và T022 (test trang quản lý) song song sau T020.
US4: T026, T027, T028, T029 song song.
```

## Implementation Strategy

- **MVP**: Setup + Foundational + US1 + US2 (nhân viên đăng ký, quản lý thấy và sửa).
- **Tiếp**: US3 (chặn chia đơn) là phần tạo giá trị hằng ngày, làm ngay sau MVP; US4 cuối.
- Mỗi story commit riêng sau `make check`.
