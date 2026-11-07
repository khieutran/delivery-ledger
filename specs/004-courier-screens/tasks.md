# Tasks: Làm mới các màn app nhân viên

**Input**: `specs/004-courier-screens/`

**Tests**: Bắt buộc, viết trước và thấy đỏ rồi mới viết code.

## Phase 1: Setup

- [x] T001 Cập nhật `docs/structure-standard.md` lên bản 1.3: mục 9 cho phép tính năng dùng `lib/data/` và `lib/core/utils/` tới khi Phase 2 thay, bỏ các dòng chênh lệch ở mục 10 khi file cũ đã xóa
- [x] T002 Chuyển viewmodel, không đổi logic: `apps/mobile/lib/presentation/viewmodels/base_viewmodel.dart` sang `apps/mobile/lib/shared/base_viewmodel.dart`, `delivery_viewmodel.dart` sang `apps/mobile/lib/features/orders/presentation/controllers/`, `income_viewmodel.dart` sang `apps/mobile/lib/features/income/presentation/controllers/`, sửa import và test

## Phase 2: Foundational

- [x] T003 Viết test màu trạng thái và tương phản 4,5:1 trong `apps/mobile/test/app/app_theme_test.dart`
- [x] T004 Viết `apps/mobile/lib/app/app_theme.dart` gồm ThemeData và `OrderStatusStyle`, dùng trong `apps/mobile/lib/main.dart`
- [x] T005 [P] Viết hàm dựng test dùng Hive tạm trong `apps/mobile/test/support/test_app.dart`
- [x] T006 [P] Viết test rồi viết `apps/mobile/lib/shared/widgets/gradient_header.dart` và `apps/mobile/lib/shared/widgets/state_view.dart` (đang tải, trống, lỗi)
- [x] T007 Viết test ba tab trong `apps/mobile/test/app/home_shell_test.dart`, viết `apps/mobile/lib/app/home_shell.dart`, tạm giữ màn cũ trong tab, sửa `apps/mobile/test/app_footer_test.dart` theo nhãn Khác

## Phase 3: User Story 1 - Danh sách đơn (P1)

**Independent Test**: Có đơn ba trạng thái, kiểm tra thẻ, số đếm, bắt đầu, kết thúc, trống, lỗi.

- [x] T008 [US1] Viết test kịch bản 1 đến 6 và SC-001 trong `apps/mobile/test/features/orders/presentation/screens/order_list_page_test.dart`
- [x] T009 [P] [US1] Viết `apps/mobile/lib/features/orders/presentation/widgets/order_card.dart`
- [x] T010 [P] [US1] Viết `apps/mobile/lib/features/orders/presentation/widgets/day_header.dart` và `shift_bar.dart`
- [x] T011 [US1] Viết `apps/mobile/lib/features/orders/presentation/screens/order_list_page.dart`, nối vào `home_shell.dart`

## Phase 4: User Story 2 - Chi tiết đơn (P1)

**Independent Test**: Hoàn thành một đơn, số tiền khớp `FeeCalculator`.

- [x] T012 [US2] Viết test kịch bản 1 đến 7 trong `apps/mobile/test/features/orders/presentation/screens/order_detail_page_test.dart`
- [x] T013 [P] [US2] Viết `apps/mobile/lib/features/orders/presentation/widgets/photo_slots.dart` và `pricing_card.dart`
- [x] T014 [P] [US2] Viết `apps/mobile/lib/features/orders/presentation/widgets/order_form.dart` dùng chung cho sửa và nhập tay
- [x] T015 [US2] Viết `apps/mobile/lib/features/orders/presentation/screens/order_detail_page.dart`, gồm sửa đơn, nối từ danh sách

## Phase 5: User Story 3 - Thêm đơn (P2)

**Independent Test**: Dán và nhập tay đều lưu được, thấy đơn trong danh sách.

- [x] T016 [US3] Viết test kịch bản 1 đến 6 và SC-002 trong `apps/mobile/test/features/orders/presentation/screens/add_order_page_test.dart`
- [x] T017 [P] [US3] Viết `apps/mobile/lib/features/orders/presentation/widgets/order_preview.dart`
- [x] T018 [US3] Viết `apps/mobile/lib/features/orders/presentation/screens/add_order_page.dart`, nối từ danh sách

## Phase 6: User Story 4 - Thu nhập (P2)

**Independent Test**: Hoàn thành hai đơn, tổng tháng và chi tiết ngày đúng.

- [x] T019 [US4] Viết test kịch bản 1 đến 4 trong `apps/mobile/test/features/income/presentation/screens/income_page_test.dart`
- [x] T020 [P] [US4] Viết `month_selector.dart`, `month_summary.dart`, `income_calendar.dart`, `day_income.dart` trong `apps/mobile/lib/features/income/presentation/widgets/`
- [x] T021 [US4] Viết `apps/mobile/lib/features/income/presentation/screens/income_page.dart`, nối vào `home_shell.dart`

## Phase 7: User Story 5 - Tab Khác (P3)

**Independent Test**: Đi vào từng mục và đăng xuất.

- [x] T022 [US5] Viết test kịch bản 1 đến 3 trong `apps/mobile/test/features/more/presentation/screens/more_page_test.dart`
- [x] T023 [US5] Viết `apps/mobile/lib/features/more/presentation/screens/more_page.dart`, nối vào `home_shell.dart`

## Phase 8: Polish

- [x] T024 Xóa `apps/mobile/lib/presentation/`, `apps/mobile/lib/core/theme/` và hằng số không còn dùng trong `apps/mobile/lib/core/constants/`, cập nhật test và mục 10 của `docs/structure-standard.md`, kiểm tra không còn file nào quá 500 dòng trong `apps/mobile/lib/features` và `apps/mobile/lib/app` (FR-011)
- [x] T025 Viết test tràn ở 320 điểm, chữ 1,5 lần cho mọi màn trong `apps/mobile/test/app/overflow_test.dart`
- [ ] T026 Chạy `make check`, chạy thật theo `specs/004-courier-screens/quickstart.md`, ghi `specs/004-courier-screens/verification.md`, trình chủ dự án duyệt

## Dependencies

Phase 1 và 2 chặn các phần sau. US1 trước US2 và US3 vì cùng nối từ danh sách. US4 và US5 độc lập. Phase 8 sau cùng.

## Parallel

T005 và T006 chạy song song. Trong mỗi story, các widget đánh dấu [P] làm song song sau khi có test.

## Implementation Strategy

MVP là US1 và US2. Mỗi story xong thì chạy test, `make check`, rồi commit.
