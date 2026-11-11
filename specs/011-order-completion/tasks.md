# Tasks: Hoàn thành đơn, thu tiền và tính công (Phase 6)

**Input**: `specs/011-order-completion/` (spec.md, plan.md, research.md, data-model.md, contracts/api.md, contracts/ui.md, quickstart.md)

**Tests**: Bắt buộc (nguyên tắc II). Task test đứng trước task code và phải thấy fail trước khi viết code. Mọi phép tính tiền có test biên (FR-015).

## Format: `[ID] [P?] [Story] Description`

- **[P]**: chạy song song được (khác file, không phụ thuộc task chưa xong)
- **[Story]**: US1…US5 theo spec.md

## Path Conventions

- Backend `backend/src/…`, test `backend/test/…`; core `packages/core/lib/src/…`, test `packages/core/test/…`
- App nhân viên `apps/mobile/lib/…`, test `apps/mobile/test/…`; trang quản lý `apps/admin/lib/…`, test `apps/admin/test/…`

---

## Phase 1: Setup

- [X] T001 Thêm `qr_flutter` (bản ổn định mới nhất tương thích Flutter 3.38) vào `packages/core/pubspec.yaml`, `flutter pub get` ở core, app, web; `make check` phần pub đạt
- [X] T002 [P] Thêm module `completions` và `earnings` vào bảng tính năng backend trong `docs/structure-standard.md` (mục 3) và tính năng `completion`, `shift` (app), `reconciliation` (web) nếu chuẩn có liệt kê; tăng phiên bản 1.9

---

## Phase 2: Foundational (chặn mọi story)

- [X] T003 Test schema `backend/test/completion-schema.e2e-spec.ts`: enum `order_status` có `COMPLETED`; có bảng `order_completions`, `completion_photos`, `order_wages`, `wage_rates`, `shifts`, `reconciliations` với cột và ràng buộc theo data-model.md (unique `order_completions.order_id`, `reconciliations.number` tự tăng); `company_settings` có `bank_bin`, `bank_account`, `bank_account_name`; `wage_rates` có đúng một dòng mặc định 120000/100000/15000/5000 hiệu lực 2026-01-01
- [X] T004 Sửa `backend/prisma/schema.prisma` và tạo migration `backend/prisma/migrations/<timestamp>_order_completion/migration.sql` theo data-model.md (enum, bảng, cột, chỉ mục, dòng bảng giá mặc định); `prisma generate`
- [X] T005 [P] Test `backend/test/orders-write.e2e-spec.ts`, `assignment.e2e-spec.ts`, `courier-reject.e2e-spec.ts`: đơn `COMPLETED` không sửa, không chia lại, không bỏ chia, không hủy, không từ chối được (như `ARRIVED`)
- [X] T006 Cập nhật các chỗ chặn theo trạng thái trong `backend/src/orders/*.service.ts`, `backend/src/courier-orders/courier-orders.service.ts` để `COMPLETED` bị chặn như `ARRIVED`
- [X] T007 [P] Test `backend/test/settings.e2e-spec.ts`: `PUT /settings` nhận `bankBin` (phải thuộc danh sách ngân hàng), `bankAccount` (6–19 chữ số), `bankAccountName` (in hoa không dấu, ≤ 50); `GET /me/payment-account` cho COURIER trả tài khoản hoặc null; nhân viên không gọi được `PUT /settings`
- [X] T008 Thêm danh sách BIN ngân hàng `backend/src/settings/banks.ts`, sửa `backend/src/settings/dto/settings.dto.ts`, `settings.service.ts`, thêm `GET /me/payment-account` (controller trong `backend/src/settings/`)
- [X] T009 [P] Test core `packages/core/test/payments/vietqr_test.dart`: payload cho BIN, tài khoản, 1.000.000đ, nội dung mã đơn đúng từng trường EMVCo và CRC-16/CCITT-FALSE (so với chuỗi tính tay); nội dung có dấu hoặc ký tự lạ bị chuẩn hóa; số tiền 0 không có trường 54; danh sách ngân hàng có tên và BIN
- [X] T010 Viết `packages/core/lib/src/payments/vietqr.dart`, `banks.dart` (cùng danh sách BIN với backend), `vietqr_view.dart` (vẽ bằng `qr_flutter`, kèm ngân hàng, số tài khoản, tên, số tiền, nội dung); xuất trong `packages/core/lib/so_giao_hang_core.dart`
- [X] T011 [P] Cập nhật nhãn và màu trạng thái `COMPLETED` "Hoàn thành": `apps/mobile/lib/features/assigned_orders/presentation/widgets/order_status_badge.dart`, `apps/admin/lib/features/orders/presentation/widgets/order_labels.dart` (kèm test hiện có của hai file)

**Checkpoint**: Schema, chặn trạng thái, tài khoản nhận tiền, VietQR sẵn sàng.

---

## Phase 3: User Story 1 - Báo cáo bày trí và thu tiền để hoàn thành đơn (Priority: P1) 🎯 MVP

**Goal**: Đơn Tới nơi → 3–5 ảnh báo cáo → thanh toán → Hoàn thành, chịu mất mạng.

**Independent Test**: quickstart mục 1.

### Tests for User Story 1 ⚠️

- [X] T012 [P] [US1] Test `backend/test/completion-photos.e2e-spec.ts`: gửi ảnh BEFORE cho đơn ARRIVED của mình → 201, gửi lại cùng id → 200 không trùng; ảnh > 1,5 MB → 400; đơn chưa ARRIVED → 409 `ORDER_NOT_ARRIVED`; đơn của người khác → 404; `GET /completion-photos/:id` trả JPEG cho ADMIN và nhân viên giữ đơn, 404 với nhân viên khác
- [X] T013 [P] [US1] Test `backend/test/completions.e2e-spec.ts`: hoàn thành đủ ba loại + tiền mặt đúng số → đơn COMPLETED, sự kiện COMPLETED, `dueVnd` = giá − cọc; thiếu AFTER → 400 `PHOTOS_MISSING`; 6 ảnh báo cáo → 400; tiền mặt lệch không ghi chú → 400; NONE khi còn phải thu > 0 → 400; TRANSFER thiếu ảnh TRANSFER hoặc chưa cài tài khoản → 400; gửi lại cùng id → 200 cùng kết quả; id khác cho đơn đã COMPLETED → 409 `ORDER_ALREADY_COMPLETED`; đơn bị lấy lại → 404; `GET /me/orders` trả `dueVnd`, `completion`
- [X] T014 [P] [US1] Test app (kể cả 409 `ORDER_ALREADY_COMPLETED` → tải lại đơn, bỏ bản chờ, không báo lỗi đỏ) `apps/mobile/test/features/completion/data/completion_draft_store_test.dart`: lưu, đọc lại sau khi mở lại box, thay ảnh theo ô, xóa nháp; `completion_queue_test.dart`: gửi ảnh tuần tự rồi bản hoàn thành, mất mạng giữ lại và thử lại, gửi lại không trùng (id cố định), 404/409 → `onRejected` và giữ ảnh 7 ngày
- [X] T015 [P] [US1] Test widget `apps/mobile/test/features/completion/presentation/screens/report_photos_screen_test.dart`: ba ô bắt buộc + 2 ô thêm; chụp (máy ảnh giả) điền ô; "Còn thiếu: Ảnh sau, Ảnh toàn cảnh"; nút Tiếp chỉ bật khi đủ; chụp lại thay ảnh; màn 320 điểm chữ 1,5 không tràn
- [X] T016 [P] [US1] Test widget `apps/mobile/test/features/completion/presentation/screens/payment_screen_test.dart`: hiện giá, cọc, còn phải thu; tiền mặt điền sẵn, lệch thì bắt ghi chú; chuyển khoản hiện VietQR đúng số tiền và nội dung, bắt ảnh chuyển khoản; chưa cài tài khoản thì tắt Chuyển khoản kèm lý do; còn phải thu 0 chỉ có Không thu thêm; không có chữ "tip"; Xác nhận hỏi lại rồi gọi controller
- [X] T017 [P] [US1] Test `apps/mobile/test/features/assigned_orders/presentation/widgets/delivery_card_test.dart` và `today_view_test.dart`: ARRIVED thiếu ảnh → nút Ảnh báo cáo, đủ ảnh → Hoàn thành đơn; COMPLETED → nhãn "Hoàn thành HH:mm · công …" không có hàng nút, không kéo được; "Đã giao" đếm COMPLETED, "Chờ giao" gồm ARRIVED; còn chờ gửi → "Chưa đồng bộ"

### Implementation for User Story 1

- [X] T018 [US1] `backend/src/completions/dto/completion.dto.ts`: parse ảnh (id, kind, base64 ≤ 1,5 MB, takenAt, vị trí) và hoàn thành (id, completedAt, photoIds, method, cashVnd, note ≤ 200, transferPhotoId)
- [X] T019 [US1] `backend/src/completions/completions.service.ts`: lưu ảnh qua `PhotoStore` (idempotent theo id), hoàn thành trong transaction (kiểm đơn ARRIVED của mình, đủ ảnh, thanh toán hợp lệ, tài khoản đã cài khi TRANSFER, tạo `order_completions`, gắn ảnh, đơn COMPLETED, sự kiện), gọi `WagesService` qua cổng để US2 nối vào (US1 để trống)
- [X] T020 [US1] `backend/src/completions/courier-completions.controller.ts`, `completion-photos.controller.ts`, `completions.module.ts`; đăng ký trong `backend/src/app.module.ts`; thêm route vào `backend/test/permission-matrix.e2e-spec.ts`
- [X] T021 [US1] Trả `dueVnd`, `completion` trong `backend/src/courier-orders/dto/courier-order.dto.ts` và `backend/src/orders/dto/order-response.dto.ts` (chi tiết đơn quản lý kèm ảnh có loại)
- [X] T022 [US1] `backend/src/runs/retention.service.ts`: dọn ảnh hoàn thành quá 365 ngày và ảnh mồ côi quá 7 ngày; thêm ca vào `backend/test/retention.e2e-spec.ts` (viết test trước trong cùng task, chạy thấy fail rồi sửa)
- [X] T023 [US1] `apps/mobile/lib/features/assigned_orders/data/courier_order.dart`: đọc `dueVnd`, `completion`, `wage`; `apps/mobile/lib/features/completion/data/completion_draft_store.dart`, `completion_queue.dart` (mẫu `RunQueue`), `completion_repository.dart` (`GET /me/payment-account` có lưu bản sao)
- [X] T024 [US1] `apps/mobile/lib/features/completion/presentation/controllers/completion_controller.dart`: trạng thái nháp theo đơn, chụp ảnh qua `PhotoTaker`, xác nhận → đưa vào hàng chờ, cập nhật trạng thái trên máy (như `RunController.statusOf`) để thẻ đổi ngay
- [X] T025 [US1] `apps/mobile/lib/features/completion/presentation/screens/report_photos_screen.dart` và `payment_screen.dart` theo contracts/ui.md
- [X] T026 [US1] Nối vào `delivery_card.dart`, `today_view.dart`, `assigned_order_detail_screen.dart`, `assigned_orders_controller.dart` (đếm Hoàn thành), `apps/mobile/lib/main.dart` (mở box Hive, tạo queue, controller), gửi hàng chờ khi có mạng cùng chỗ với `RunQueue`
- [X] T027 [US1] Trang quản lý: mục Hoàn thành trong chi tiết đơn `apps/admin/lib/features/orders/presentation/widgets/completion_section.dart` (ảnh có nhãn, thanh toán) kèm test `apps/admin/test/features/orders/presentation/widgets/completion_section_test.dart` (viết trước)
- [X] T028 [US1] Chạy test backend, app, web của US1; chạy máy ảo quickstart mục 1 (kể cả mất mạng), chụp màn vào `specs/011-order-completion/screens/`; ghi `specs/011-order-completion/verification.md`

**Checkpoint**: Một đơn đi tới Hoàn thành, có ảnh và thanh toán.

---

## Phase 4: User Story 2 - Máy chủ tính công giao cho từng đơn (Priority: P1)

**Goal**: Công mỗi đơn theo bảng giá, đơn đầu theo tuyến, lưu số tiền và mức áp dụng.

**Independent Test**: quickstart mục 2.

### Tests for User Story 2 ⚠️

- [X] T029 [P] [US2] Test thuần `backend/src/earnings/wage-calculator.spec.ts`: 0 m, 15.000 m, 15.001 m (5đ), 18.400 m (17.000đ), thiếu km (0, `missingKm`), đơn đầu và đơn sau, bảng giá khác mặc định, làm tròn tới đồng
- [X] T030 [P] [US2] Test `backend/test/wages.e2e-spec.ts`: tuyến A(1), B(2); B hoàn thành trước → B tạm đơn đầu; A hoàn thành → A đơn đầu, B đơn sau; A bị lấy lại trước khi hoàn thành → B đơn đầu; sửa km B trước chốt ca → phí km mới, sự kiện `WAGE_CHANGED`; sau chốt ca → không đổi, có `note`; bảng giá mới hiệu lực ngày mai không đổi công đơn hôm nay, đơn ngày mai dùng giá mới; hai mức cùng ngày → mức tạo sau; `GET /me/orders` và `GET /orders/:id` trả `wage` kèm mức áp dụng
- [X] T031 [P] [US2] Test app `delivery_card_test.dart`: nhãn hoàn thành ghi công máy chủ trả (định dạng `120.000đ`), chưa đồng bộ thì ghi "công tạm tính sau khi gửi"

### Implementation for User Story 2

- [X] T032 [US2] `backend/src/earnings/wage-calculator.ts` (hàm thuần theo R2)
- [X] T033 [US2] `backend/src/earnings/wages.service.ts`: chọn mức áp dụng theo ngày giao, `computeFor(order)`, `recomputeDay(courierId, day)` dùng thứ tự `RoutesService.forCourier`, chỉ dòng chưa vào ca, ghi `note` và sự kiện `WAGE_CHANGED`; `earnings.module.ts`
- [X] T034 [US2] Gọi `WagesService` từ `CompletionsService.complete` và từ `RunsService.editKm` (của nhân viên và quản lý), trong cùng transaction. (Bỏ móc vào chia lại/bỏ chia/hủy: đơn đầu chỉ xét các đơn đã hoàn thành, mà đơn hoàn thành không chia lại hay hủy được — nền T005/T006.)
- [X] T035 [US2] Trả `wage` trong DTO đơn nhân viên và quản lý; hiện công trên thẻ app (`delivery_card.dart`) và trong chi tiết đơn web (`completion_section.dart`, có nhãn "Thiếu km" khi `missingKm`)
- [X] T036 [US2] Chạy test US2, cập nhật `verification.md`

**Checkpoint**: Công đúng với tính tay ở mọi trường hợp biên.

---

## Phase 5: User Story 3 - Chốt ca cuối ngày (Priority: P1)

**Goal**: Chốt ca khi tab Đang giao hết đơn; ba số do máy chủ tính.

**Independent Test**: quickstart mục 3.

### Tests for User Story 3 ⚠️

- [X] T037 [P] [US3] Test `backend/test/shifts.e2e-spec.ts`: `GET /me/shift` trả đơn chưa vào ca và ba tổng; còn đơn CONTACTED/ON_THE_WAY/ARRIVED ngày ≤ hôm nay → 409 `SHIFT_ORDERS_OPEN` kèm số; không có đơn → 409 `SHIFT_EMPTY`; chốt → ca có cash, wage, due đúng (kể cả âm), các dòng công có `shiftId`; gửi lặp cùng id → 200 một ca; đơn ngày mai chưa giao không chặn; chốt hai ca trong ngày khi phát sinh đơn; `GET /me/shifts` có `reconciled`
- [X] T038 [P] [US3] Test app `apps/mobile/test/features/shift/presentation/screens/shift_screen_test.dart`: danh sách và ba số do máy chủ trả; đơn chờ gửi có nhãn "Chưa gửi, công tính sau khi gửi" và không cộng vào tổng; "Công ty trả bạn" khi âm; nút Chốt ca tắt kèm từng lý do (còn đơn đang giao, còn bản chờ gửi, chưa có đơn); chốt thành công hiện kết quả; lịch sử có nhãn; tab Khác có mục Ca làm; tab Đang giao trống có nút Ca làm

### Implementation for User Story 3

- [X] T039 [US3] `backend/src/earnings/shifts.service.ts`, `shifts.controller.ts` (`me/shift`, `me/shifts`), khóa theo nhân viên trong transaction; DTO; permission matrix
- [X] T040 [US3] `apps/mobile/lib/features/shift/data/shift_repository.dart`, `presentation/controllers/shift_controller.dart`, `presentation/screens/shift_screen.dart`; mục Ca làm trong `apps/mobile/lib/features/more/presentation/screens/more_page.dart`; nút Ca làm ở trạng thái trống của `today_view.dart`
- [X] T041 [US3] Chạy test US3, máy ảo quickstart mục 3, cập nhật `verification.md`

**Checkpoint**: Nhân viên chốt ca, thấy tiền phải nộp.

---

## Phase 6: User Story 4 - Quản lý tick đơn và tạo phiếu đối soát (Priority: P2)

**Goal**: Phiếu đối soát cho các đơn được tick; xem ca.

**Independent Test**: quickstart mục 4 bước 1–3.

### Tests for User Story 4 ⚠️

- [ ] T042 [P] [US4] Test `backend/test/reconciliations.e2e-spec.ts`: preview trả tổng đúng (tiền mặt, chuyển khoản, công, phải nộp, đơn chưa vào ca); tạo phiếu → số tăng dần, đơn có `reconciliationId` và sự kiện `RECONCILED`, ca `reconciled` khi đủ; đơn đã có phiếu → 409 cả phiếu; đơn chưa hoàn thành → 400; lệch không ghi chú → 400; `transfersChecked` khác true → 400; gửi lặp cùng id → một phiếu; phải nộp âm; COURIER bị 403; `GET /orders?reconciled=false`; `GET /shifts`
- [ ] T043 [P] [US4] Test web `apps/admin/test/features/reconciliation/presentation/screens/reconciliation_page_test.dart`: lọc, tick, tick tất cả, thanh tổng lấy từ preview, nhãn "Nhân viên chưa chốt ca", hộp thoại tạo phiếu (điền sẵn, bắt ghi chú khi lệch, bắt tick đã đối chiếu), sau khi tạo các đơn biến khỏi danh sách; danh sách phiếu, chi tiết phiếu; danh sách ca

### Implementation for User Story 4

- [ ] T044 [US4] `backend/src/earnings/reconciliations.service.ts`, `reconciliations.controller.ts`, `shifts-admin.controller.ts`, DTO; lọc `reconciled` trong `backend/src/orders/dto/order-query.dto.ts` và service; permission matrix
- [ ] T045 [US4] `apps/admin/lib/features/reconciliation/` (data, controllers, trang Đối soát, phiếu, ca) và mục menu trong khung trang quản lý
- [ ] T046 [US4] Chạy test US4, thử trang quản lý (playwright) quickstart mục 4, cập nhật `verification.md`

---

## Phase 7: User Story 5 - Cài đặt bảng giá công và tài khoản nhận tiền (Priority: P2)

**Goal**: Quản lý sửa bảng giá có ngày hiệu lực và tài khoản nhận tiền.

**Independent Test**: spec US5.

### Tests for User Story 5 ⚠️

- [ ] T047 [P] [US5] Test `backend/test/wage-rates.e2e-spec.ts`: `GET /wage-rates` có mức hiện tại và lịch sử; `POST` hợp lệ; ngày trước hôm nay → 400; số âm → 400; COURIER 403
- [ ] T048 [P] [US5] Test web `apps/admin/test/features/settings/presentation/screens/settings_page_test.dart`: mục Tài khoản nhận tiền (chọn ngân hàng, kiểm số tài khoản, tên in hoa không dấu, xem trước VietQR 10.000đ); mục Bảng giá công (mức hiện tại, lịch sử, thêm mức mới, chặn ngày quá khứ)

### Implementation for User Story 5

- [ ] T049 [US5] `backend/src/earnings/wage-rates.service.ts`, `wage-rates.controller.ts`, DTO; permission matrix
- [ ] T050 [US5] `apps/admin/lib/features/settings/` thêm hai mục theo contracts/ui.md
- [ ] T051 [US5] Chạy test US5, thử trang quản lý, cập nhật `verification.md`

---

## Phase 8: Polish & Cross-Cutting

- [ ] T052 [P] Rà `grep -rni "tip" apps/*/lib packages/core/lib backend/src` không còn chữ tip ở giao diện hay dữ liệu (FR-008)
- [ ] T053 [P] Cập nhật `README.md` (Phase 6: hoàn thành đơn, ca, đối soát, cài tài khoản nhận tiền), `docs/master-plan.md` mục 8 ghi câu 4, 7 đã chốt
- [ ] T054 Dữ liệu giả: `backend/src/seed/` có tài khoản nhận tiền giả để chạy thử ngay
- [ ] T055 `make check` 6 phần đạt; đi hết quickstart trên máy ảo và trang quản lý; hoàn thiện `verification.md` (SC-001…SC-006, ảnh), nêu rõ màn hoặc phần giao diện thay đổi

---

## Dependencies & Execution Order

- Phase 1 → Phase 2 → các story.
- US1 trước US2 (US2 nối tính công vào bước hoàn thành); US3 cần US2 (tổng công); US4 cần US3 (trạng thái ca) nhưng phần phiếu chỉ cần US1, US2; US5 độc lập sau Phase 2 (bảng giá mặc định đã có từ migration).
- Trong mỗi story: test trước, thấy fail, rồi code; không sửa file khi `make check` đang chạy; commit cuối mỗi story.

### Parallel Opportunities

- T005, T007, T009, T011 song song sau T004.
- US1: T012–T017 song song; backend (T018–T022) song song với app (T023–T026) sau khi có test.
- US4 và US5 làm song song được sau US3.

## Parallel Example: User Story 1

```text
T012 completion-photos e2e | T013 completions e2e | T014 draft store + queue | T015 report photos screen | T016 payment screen | T017 card
```

## Implementation Strategy

### MVP

Phase 1–2 + US1 + US2 + US3: nhân viên hoàn thành đơn, thấy công, chốt ca. Báo chủ dự án thử rồi làm US4, US5.

### Incremental Delivery

1. Nền (schema, VietQR) → 2. Hoàn thành đơn → 3. Công → 4. Chốt ca → 5. Đối soát → 6. Cài đặt → 7. Hoàn thiện.

## Notes

- Không in mật khẩu; tài khoản ngân hàng trong seed là giả.
- Không gộp `main`; push và PR theo yêu cầu chủ dự án.
