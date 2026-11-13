---
description: "Danh sách task Phase 012: tab Thu nhập và tab Giao hàng"
---

# Tasks: Tab Thu nhập và tab Giao hàng của app nhân viên

**Input**: `specs/012-courier-income/` (spec.md, plan.md, research.md, data-model.md, contracts/, quickstart.md, mock/thu-nhap.html)

**Tests**: Bắt buộc (nguyên tắc II, TDD): mỗi task test đứng trước task code của nó và phải thấy đỏ đúng lý do trước khi viết code. Bật test DB bằng `bt.sh up` trước khi chạy e2e riêng lẻ (bài học Phase 6).

**Organization**: Theo user story. US1 (Ngày, P1) và US3 (Giao hàng, P1) là MVP; US2 (Tháng, P2); US4 (bỏ chỗ cũ, P3).

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Kiểm nhánh `012-courier-income` tách từ `main` đã có Phase 6; `make up`; `make check` đạt trên nhánh trước khi sửa (ghi vào `specs/012-courier-income/verification.md`)

---

## Phase 2: Foundational (API thu nhập và nền app)

**Purpose**: Hai API đọc ở máy chủ, model đọc JSON, bản lưu và controller trên app, tab giữa trong `HomeShell`. US1 và US2 đều cần.

### Tests ⚠️

- [ ] T002 [P] Test e2e `backend/test/income.e2e-spec.ts` cho `GET /me/income/day`: đơn của ngày theo ngày giao, sắp theo giờ hoàn thành, mỗi đơn có phí đơn, phí km, km, công, đơn đầu, `closed`; `wageVnd` gồm cả đơn chưa chốt; `pending` true/false; ca chốt trong ngày (giờ VN) kèm `reconciled`; ca chốt sau nửa đêm thuộc ngày chốt, đơn thuộc ngày giao; ngày không có đơn trả mảng rỗng; `day` sai dạng hoặc sau hôm nay → 400; nhân viên khác không thấy đơn của mình; quản lý 403
- [ ] T003 [P] Test e2e trong cùng file cho `GET /me/income/month`: chỉ đơn đã vào ca vào `wageVnd`, `orderFeeVnd`, `kmFeeVnd`, `orderCount`, `dayCount`; đơn chưa chốt vào `pending`; `days` CLOSED / PENDING (ngày có cả đơn đã chốt và chưa chốt là CLOSED); chốt ca thì ngày chuyển CLOSED và tổng tăng đúng; `shifts` mới nhất trước theo giờ chốt trong tháng; tháng trống trả 0; `month` sai dạng hoặc sau tháng hiện tại → 400; quản lý 403; chạy được với `TZ=UTC`
- [ ] T004 [P] Thêm hai route vào `backend/test/permission-matrix.e2e-spec.ts` (ẩn danh 401, nhân viên 200, quản lý 403)
- [ ] T005 [P] Test `apps/mobile/test/features/income/data/income_models_test.dart`: `IncomeDay.fromJson` và `IncomeMonth.fromJson` đọc đúng JSON như `contracts/api.md` (dán nguyên mẫu máy chủ trả, bài học Phase 6), thiếu trường tùy chọn không lỗi
- [ ] T006 [P] Test `apps/mobile/test/features/income/data/income_cache_test.dart`: lưu, đọc lại theo khóa `day:`/`month:`/`shift:current` kèm giờ tải; xóa hết khi đăng xuất (box dạng bytes như Phase 6)
- [ ] T007 [P] Test `apps/mobile/test/features/income/presentation/controllers/income_controller_test.dart`: tải ngày/tháng; mất mạng dùng bản lưu và cờ offline kèm giờ; không có bản lưu thì lỗi; đổi ngày, đổi tháng; không tiến quá hôm nay/tháng hiện tại; ngày VN tính đúng khi máy chạy `TZ=UTC`
- [ ] T008 [P] Sửa `apps/mobile/test/app/home_shell_test.dart`: ba tab theo thứ tự Giao Hàng, Thu nhập, Khác (`tab-income`), mở app chọn Giao Hàng, chọn Thu nhập thì hiện `IncomeScreen`

### Implementation

- [ ] T009 `backend/src/earnings/dto/income.dto.ts` (đọc `day`, `month`, dạng trả về), `backend/src/earnings/income.service.ts` (cộng từ `order_wages`, `shifts`, `order_completions`, `orders`; ngày giờ VN), `backend/src/earnings/income.controller.ts` (`@Roles('COURIER')`), đăng ký trong `backend/src/earnings/earnings.module.ts`; T002–T004 xanh
- [ ] T010 [P] `apps/mobile/lib/features/income/data/income_models.dart`, `income_repository.dart`, `income_cache.dart`; T005, T006 xanh
- [ ] T011 `apps/mobile/lib/features/income/presentation/controllers/income_controller.dart`; T007 xanh
- [ ] T012 `apps/mobile/lib/app/home_shell.dart` (tab giữa, `IndexedStack` ba con) và `apps/mobile/lib/main.dart` (mở box `income_cache`, tạo repository/controller, xóa box khi đăng xuất); `IncomeScreen` tạm có hai tab con rỗng; T008 xanh

**Checkpoint**: API trả đúng số; app có tab Thu nhập.

---

## Phase 3: User Story 1 - Chốt ca và xem công của ngày (Priority: P1) 🎯 MVP

**Goal**: Tab con Ngày: Ca đang mở + Chốt ca, đơn của ngày, ca đã chốt trong ngày, lùi/tiến ngày.

**Independent Test**: spec US1 (2 đơn hoàn thành → ba số 2.000.000 / 220.000 / 1.780.000đ, Chốt ca, ca hiện Chờ đối soát, lùi ngày).

### Tests ⚠️

- [ ] T013 [P] [US1] Test `apps/mobile/test/features/income/presentation/widgets/open_shift_card_test.dart` và bổ sung test `ShiftController` (mất mạng dùng bản lưu `shift:current`: hiện ba số đã tải kèm giờ, Chốt ca tắt; chưa có bản lưu thì báo chưa có mạng): ba số `shift-cash`/`shift-wage`/`shift-due`, số âm "Công ty trả bạn", thanh chia, `shift-close` tắt kèm ba lý do Phase 6 (còn đơn đang giao, còn đơn chưa gửi, chưa có đơn), hỏi lại rồi chốt, mất mạng báo lỗi và bấm lại không tạo ca thứ hai (dùng `ShiftController` giả)
- [ ] T014 [P] [US1] Test `apps/mobile/test/features/income/presentation/widgets/day_view_test.dart`: đầu màn "Công hôm nay" + "· chờ chốt ca" khi `pending`; đơn có phần tách "Đơn đầu 120.000đ + km 11.000đ (17,2 km)" và công, không có cách trả hay tiền thu; đơn chưa gửi "công tính sau khi gửi"; ca đã chốt trong ngày kèm nhãn đối soát; ngày khác hôm nay không có `open-shift`; `income-next` tắt ở hôm nay; dòng `income-offline` khi dùng bản lưu; màn 320 điểm chữ 1,5 lần không tràn

### Implementation

- [ ] T015 [US1] `apps/mobile/lib/features/income/presentation/widgets/open_shift_card.dart` (dùng `ShiftController`); sửa `apps/mobile/lib/features/shift/presentation/controllers/shift_controller.dart` nhận `IncomeCache` để lưu/đọc `shift:current`; T013 xanh
- [ ] T016 [US1] `apps/mobile/lib/features/income/presentation/widgets/day_view.dart` và tab con Ngày trong `apps/mobile/lib/features/income/presentation/screens/income_screen.dart` (kéo để làm mới, tải lại sau khi chốt ca hoặc hoàn thành đơn; với hôm nay ghép thêm các đơn đã bấm hoàn thành trên máy mà chưa gửi, lấy từ `CompletionController`, ghi "công tính sau khi gửi" và không cộng vào số máy chủ); T014 xanh
- [ ] T017 [US1] Chạy quickstart mục 2 trên máy ảo, chụp ảnh `specs/012-courier-income/screens/`, ghi `verification.md`

**Checkpoint**: Chốt ca làm được ở tab Thu nhập.

---

## Phase 4: User Story 3 - Tab Giao hàng hai mục (Priority: P1) 🎯 MVP

**Goal**: Tab trên "Giao hàng", mục Đang giao (mở) và Đã giao (thu gọn), bỏ nút Chốt ca.

**Independent Test**: spec US3 (3 chưa giao + 2 đã giao → "Đang giao · 3" mở, "Đã giao · 2" thu gọn; hoàn thành một đơn đổi số ngay).

### Tests ⚠️

- [ ] T018 [P] [US3] Sửa `apps/mobile/test/features/assigned_orders/presentation/screens/today_view_test.dart`: `section-going` "Đang giao · N" mở sẵn với đơn chưa Hoàn thành theo thứ tự tuyến; `section-done` "Đã giao · M" thu gọn, có tổng công, mở ra là thẻ Hoàn thành theo giờ hoàn thành; bấm tiêu đề mở/đóng; hoàn thành một đơn (kể cả bản chưa gửi) chuyển mục ngay; kéo đổi thứ tự chỉ trong Đang giao, đơn đã tới vẫn cố định; Đang giao trống hiện `all-delivered` với câu chỉ sang tab Thu nhập; không còn `shift-open`; đơn quá hạn mang sang (carry-over) nằm đầu mục Đang giao; 20 đơn (12 đã giao, 8 chưa giao): 8 thẻ chưa giao hiện ngay sau tiêu đề Đang giao, không có thẻ Hoàn thành nào trước chúng (SC-003)
- [ ] T019 [P] [US3] Sửa `apps/mobile/test/features/assigned_orders/presentation/screens/assigned_orders_screen_test.dart`: tab trên "Giao hàng (n)" và "Chờ liên hệ (n)"; ba số đầu màn giữ nguyên; dựng lại màn thì về mặc định mở/đóng

### Implementation

- [ ] T020 [US3] Sửa `apps/mobile/lib/features/assigned_orders/presentation/screens/today_view.dart` (tiêu đề mục trong `header`, mục Đã giao ở `footer`, trạng thái mở/đóng, bỏ `shift-open` và `onOpenShift`, ô `all-delivered` gọi `onOpenIncome`); T018 xanh
- [ ] T021 [US3] Sửa `apps/mobile/lib/features/assigned_orders/presentation/screens/assigned_orders_screen.dart` (nhãn tab, truyền `onOpenIncome` thay `onOpenShift`) và `apps/mobile/lib/app/home_shell.dart` (chuyển sang tab Thu nhập); T019 xanh
- [ ] T022 [US3] Chạy quickstart mục 1 bước 1–5 trên máy ảo, ghi `verification.md`

---

## Phase 5: User Story 2 - Tháng bằng lịch (Priority: P2)

**Goal**: Tab con Tháng theo thiết kế Thu Nhập Phase 004, chỉ tính đơn đã chốt ca.

**Independent Test**: spec US2 (tổng 740.000đ, 2 ngày làm, 7 đơn; ngày 13 nét đứt; chốt ca → 971.000đ, ngày 13 xanh; bấm ngày 11 → tab Ngày 11/11).

### Tests ⚠️

- [ ] T023 [P] [US2] Test `apps/mobile/test/features/income/presentation/widgets/month_calendar_test.dart`: tuần bắt đầu thứ Hai, ngày tháng trước/sau mờ; CLOSED tròn xanh, PENDING nét đứt, hôm nay có vòng; chú thích ba kiểu; bấm ngày có đơn gọi `onOpenDay`, ngày không đi làm không bấm được; ô bấm ≥ 44 điểm
- [ ] T024 [P] [US2] Test `apps/mobile/test/features/income/presentation/widgets/month_view_test.dart`: đầu màn "Tổng tháng N"; hàng `month-<m>` 6 tháng, tháng sau tắt; `pending-box` khi có đơn chờ, không có thì ẩn; thẻ Ngày làm / Đơn hàng / Phí đơn / Phí km, không có tiền mặt hay chuyển khoản; danh sách ca mới nhất trước kèm nhãn đối soát, bấm ca mở ngày chốt; tháng trống "Chưa chốt ca nào trong tháng"; màn 320 điểm chữ 1,5 lần không tràn

### Implementation

- [ ] T025 [P] [US2] `apps/mobile/lib/features/income/presentation/widgets/month_calendar.dart` (nét đứt bằng `CustomPainter`); T023 xanh
- [ ] T026 [US2] `apps/mobile/lib/features/income/presentation/widgets/month_view.dart`, tab con Tháng và chọn năm trong `income_screen.dart`, bấm ngày/ca chuyển sang tab Ngày; T024 xanh
- [ ] T027 [US2] Chạy quickstart mục 3 trên máy ảo, ghi `verification.md`

---

## Phase 6: User Story 4 - Bỏ chỗ cũ của Ca làm (Priority: P3)

- [ ] T028 [P] [US4] Sửa `apps/mobile/test/features/more/presentation/screens/more_page_test.dart` (không còn `more-shift`); xóa `apps/mobile/test/features/shift/presentation/screens/shift_screen_test.dart` sau khi đối chiếu mọi trường hợp chốt ca trong đó đã có ở `open_shift_card_test.dart` (T013), thiếu thì chuyển sang trước khi xóa
- [ ] T029 [US4] Xóa `apps/mobile/lib/features/shift/presentation/screens/shift_screen.dart`, mục Ca làm trong `apps/mobile/lib/features/more/presentation/screens/more_page.dart`, tham số `onOpenShift` còn lại trong `home_shell.dart`; `grep -rn "ShiftScreen\|more-shift\|shift-open\|onOpenShift" apps/mobile` không còn; T028 xanh
- [ ] T030 [US4] Chạy quickstart mục 1 bước 6, ghi `verification.md`

---

## Phase 7: Polish & Cross-Cutting

- [ ] T031 [P] Chạy test thu nhập (backend e2e và app) với `TZ=UTC`; rà `grep -rni "tip" apps/mobile/lib` không có
- [ ] T032 [P] Cập nhật `README.md` (tab Thu nhập, hai mục Giao hàng), `docs/master-plan.md` (Phase 012), `docs/structure-standard.md` nếu cần thêm quy tắc test đọc JSON thật
- [ ] T033 `make check` 6 phần đạt; đi hết quickstart; hoàn thiện `specs/012-courier-income/verification.md` (SC-001…SC-005, ảnh, đối chiếu bản mẫu, nêu rõ phần giao diện bị bỏ: nút Chốt ca trên tab Giao hàng, mục Ca làm ở tab Khác, màn Ca làm riêng)

---

## Dependencies & Execution Order

- Phase 1 → Phase 2 (chặn mọi story).
- US1 (Phase 3) cần Phase 2. US3 (Phase 4) chỉ cần T012 (tab Thu nhập để chỉ sang), làm được song song với US1. US2 (Phase 5) cần Phase 2. US4 (Phase 6) cần US1 (chốt ca đã ở tab Thu nhập) và US3.
- Trong mỗi phase: test → thấy đỏ → code → xanh.

### Parallel Opportunities

- Phase 2: T002–T008 khác file, viết song song; T009 (backend) song song với T010–T012 (app).
- US1 và US3 làm song song sau Phase 2; T023, T024 song song; T025 song song với phần đầu T026.

## Implementation Strategy

MVP = Phase 1–4 (API, tab Thu nhập Ngày với Chốt ca, tab Giao hàng hai mục): báo chủ dự án thử trên máy ảo/APK trước khi làm US2 (Tháng) và US4 (dọn chỗ cũ). Sau đó Phase 5–7, `make check`, push và mở PR.
