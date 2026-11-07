# Tasks: Gói, bảng giá và nhận đơn trên trang quản lý

**Input**: `specs/005-order-intake/`

**Tests**: Bắt buộc. Task test đứng trước task code và phải thấy đỏ trước khi viết code.

## Phase 1: Setup

- [x] T001 Thêm `excel` 4.0.6 và `file_selector` 1.1.0 vào `apps/admin/pubspec.yaml`, chạy `flutter pub get` ở gốc
- [x] T002 Cập nhật `docs/structure-standard.md` mục 3 và 5: thêm `src/catalog`, `src/orders`, `packages/core/lib/src/orders/`; tăng phiên bản

## Phase 2: Foundational

- [x] T003 Viết test schema trong `backend/test/order-schema.e2e-spec.ts`: bảng, ràng buộc tiền không âm, `number` tự tăng duy nhất, `phones` là mảng, mã hiển thị dạng `DH000123`
- [x] T004 Thêm model Package, CeremonyTemplate, TemplateItem, Customer, Order, OrderItem, OrderImport và enum `order_status`, `order_source` vào `backend/prisma/schema.prisma`, tạo migration `backend/prisma/migrations/<timestamp>_order_intake/`
- [x] T005 [P] Viết test danh sách quận/huyện trong `backend/src/orders/districts.spec.ts` và `packages/core/test/orders/districts_test.dart`, cùng đọc bảng đối chiếu `specs/005-order-intake/contracts/districts.json`
- [x] T006 [P] Viết `backend/src/orders/districts.ts` và `packages/core/lib/src/orders/districts.dart` theo `contracts/districts.json`
- [x] T007 Viết test seed trong `backend/test/seed.e2e-spec.ts`: 7 gói đúng giá FR-011, các mẫu trong file mẫu, chạy lại không tạo trùng, không ghi đè giá đã sửa
- [x] T008 Thêm gói và mẫu vào `backend/src/seed/seed.ts`
- [x] T009 [P] Viết test đọc tiền và giờ trong `packages/core/test/orders/vnd_test.dart` và `packages/core/test/orders/order_text_parser_test.dart`: các dạng giá FR-003, "2h chiều" ra 14:00, "9h cúng", "10h30", "16h", giờ hỏng ra rỗng, cọc từ ghi chú
- [x] T010 Chuyển `apps/mobile/lib/core/utils/text_parser.dart` thành `packages/core/lib/src/orders/order_text_parser.dart`, `order_draft.dart`, `vnd.dart`, sửa lỗi giờ chiều, xuất qua `packages/core/lib/so_giao_hang_core.dart`; app nhân viên dùng bản trong core, xóa file cũ, test `apps/mobile` vẫn xanh
- [x] T011 Viết test khung điều hướng trong `apps/admin/test/app/admin_shell_test.dart`: ba mục Đơn hàng, Bảng giá, Nhân viên; tên quản lý, hồ sơ, đăng xuất và trạng thái kết nối ở đầu khung như màn chính hiện tại
- [x] T011b Viết `apps/admin/lib/app/admin_shell.dart`, nối vào `auth_gate.dart`, chuyển trạng thái kết nối từ `home_page.dart` vào khung rồi xóa `home_page.dart` và test của nó

## Phase 3: User Story 4 - Gói, mẫu và bảng giá (P2, làm trước vì US1 và US3 cần danh mục)

**Independent Test**: Đổi giá gói, đơn cũ không đổi.

- [x] T012 [US4] Viết test e2e `backend/test/catalog.e2e-spec.ts`: liệt kê, tạo, sửa, ngừng dùng gói; tạo, sửa mẫu và thay hàng hóa; tên trùng 409; giá âm 400
- [x] T013 [US4] Viết `backend/src/catalog/` gồm dto, `packages.controller.ts`, `packages.service.ts`, `templates.controller.ts`, `templates.service.ts`, `catalog.module.ts`, nối vào `app.module.ts`
- [x] T014 [P] [US4] Viết test widget `apps/admin/test/features/catalog/presentation/screens/catalog_page_test.dart`
- [x] T015 [US4] Viết `apps/admin/lib/features/catalog/data/catalog_repository.dart` và `presentation/screens/catalog_page.dart`, `presentation/widgets/`

## Phase 4: User Story 2 - Danh sách đơn (P1)

**Independent Test**: Có đơn ở nhiều quận, lọc một quận và một ngày ra đúng số đơn.

- [x] T016 [US2] Viết test e2e `backend/test/orders-list.e2e-spec.ts`: lọc nhiều quận, khoảng ngày, trạng thái, tìm theo tên, số điện thoại, mã đơn; sắp theo ngày giờ, quận, giá; `districtCounts`; 500 đơn trả về dưới 1 giây
- [x] T017 [US2] Viết `backend/src/orders/orders.controller.ts`, `orders.service.ts` phần đọc, `dto/order-query.dto.ts`, `dto/order-response.dto.ts` (có `code` dạng `DH` + 6 chữ số), `orders.module.ts`
- [x] T018 [P] [US2] Viết test widget `apps/admin/test/features/orders/presentation/screens/orders_page_test.dart`: bộ lọc, số đơn theo quận, chọn nhiều và tổng giá, trạng thái trống và lỗi
- [x] T019 [US2] Viết `apps/admin/lib/features/orders/data/orders_repository.dart`, `presentation/controllers/orders_controller.dart`, `presentation/screens/orders_page.dart`, `presentation/widgets/`

## Phase 5: User Story 1 - Nhập đơn từ Excel (P1)

**Independent Test**: Nhập `don-hang-mau.xlsx` được 28 đơn đúng trường, nhập lại thì 28 dòng trùng.

- [x] T020 [P] [US1] Viết test `packages/core/test/orders/order_table_row_test.dart`: 12 cột thành OrderDraft, dòng thiếu trường có lý do lỗi, tiền cọc lớn hơn giá báo lỗi, ngày đã qua là cảnh báo, ô có hai số điện thoại giữ cả hai và số đầu là số chính, gói hoặc mẫu không có trong danh mục được đánh dấu, giá khác giá gói hiện hành ra số chênh lệch, hai dòng trùng nhau trong cùng file thì dòng sau bị đánh dấu trùng
- [x] T021 [US1] Viết `packages/core/lib/src/orders/order_table_row.dart`
- [x] T022 [P] [US1] Viết test `apps/admin/test/features/orders/data/xlsx_reader_test.dart` đọc chính file `specs/005-order-intake/don-hang-mau.xlsx`: 28 dòng, ô ngày dạng chữ và dạng số, bỏ dòng trống, quá 500 dòng báo lỗi
- [x] T023 [US1] Viết `apps/admin/lib/features/orders/data/xlsx_reader.dart`
- [x] T024 [US1] Viết test e2e `backend/test/order-import.e2e-spec.ts`: kiểm tra trùng với đơn có sẵn, lưu các dòng chọn trong một giao dịch, một dòng sai thì không lưu dòng nào, tạo hoặc dùng lại khách theo số chính, ghi `order_imports`
- [x] T025 [US1] Viết `backend/src/orders/order-import.service.ts`, `dto/order-input.dto.ts`, route `POST /orders/import/check` và `POST /orders/import`
- [x] T026 [P] [US1] Viết test widget `apps/admin/test/features/orders/presentation/screens/import_page_test.dart`: xem trước, sửa dòng lỗi, bỏ dòng, dòng trùng mặc định không chọn, dòng có gói hoặc mẫu lạ cho chọn lại hoặc giữ nguyên, hiện chênh lệch giá, lưu xong về danh sách
- [x] T027 [US1] Viết `apps/admin/lib/features/orders/presentation/screens/import_page.dart` và widget bảng xem trước

## Phase 6: User Story 3 - Tạo, sửa, hủy đơn (P2)

**Independent Test**: Dán tin nhắn có "2h chiều", lưu, giờ là 14:00.

- [x] T028 [US3] Viết test e2e `backend/test/orders-write.e2e-spec.ts`: tạo, sửa, hủy; đơn đã hủy sửa bị 409; đổi giá gói không đổi giá đơn (SC-005)
- [x] T029 [US3] Viết phần ghi trong `backend/src/orders/orders.service.ts`, route `POST /orders`, `PATCH /orders/:id`, `POST /orders/:id/cancel`
- [x] T030 [P] [US3] Viết test widget `apps/admin/test/features/orders/presentation/screens/order_form_page_test.dart`: dán tin nhắn điền sẵn, chọn gói điền giá, chọn mẫu điền hàng hóa, đổi mẫu hỏi trước, lỗi cạnh trường, hủy có xác nhận, từ lúc dán tới lúc lưu xong tối đa 3 thao tác (SC-004)
- [x] T031 [US3] Viết `apps/admin/lib/features/orders/presentation/screens/order_form_page.dart` và widget bảng hàng hóa

## Phase 7: User Story 5 - Phân quyền (P1)

- [x] T032 [US5] Thêm mọi route mới vào `backend/test/permission-matrix.e2e-spec.ts` cho ba vai trò, kèm trường hợp mật khẩu tạm trong `backend/test/temporary-password.e2e-spec.ts`
- [x] T033 [US5] Chạy `backend/test/route-permissions.e2e-spec.ts`, mọi route mới có khai báo quyền

## Phase 8: Polish

- [x] T034 Viết test tràn cho các màn mới ở 1280x800 và 1024x768, chữ 1,5 lần, trong `apps/admin/test/app/overflow_test.dart`
- [x] T035 Cập nhật `README.md`, `MEMORY.md`, `docs/structure-standard.md` mục 10, kiểm tra không file mới nào quá 500 dòng
- [ ] T036 Chạy `make check`, chạy thật theo `specs/005-order-intake/quickstart.md`, ghi `specs/005-order-intake/verification.md`, trình chủ dự án duyệt

## Dependencies

Phase 1 và 2 chặn tất cả. US4 trước US1 và US3 vì cần danh mục gói và mẫu. US2 trước US1 vì nhập xong về danh sách. US5 bổ sung bảng quyền sau khi có đủ route. Polish sau cùng.

## Parallel

T005 và T009 chạy song song. Trong mỗi story, test widget [P] viết song song với test e2e.

## Implementation Strategy

MVP là Foundational, US4, US2 và US1: nhập được file Excel và lọc theo quận. Mỗi story xong thì chạy `make check` rồi commit.

## Vòng duyệt giao diện: men lam (chủ dự án duyệt bản mẫu ngày 07/11/2026)

- [x] T037 Viết test lịch âm trong `packages/core/test/calendar/lunar_date_test.dart` (Tết 2026, tháng nhuận 2025, các ngày trong file mẫu), rồi viết `packages/core/lib/src/calendar/lunar_date.dart`
- [x] T038 Viết test con dấu trạng thái, hình mâm cúng, khung chỉ đôi, thanh chọn đơn vàng thếp trong `apps/admin/test/shared/widgets/men_lam_test.dart`, rồi viết `apps/admin/lib/shared/widgets/men_lam.dart` và màu trong `apps/admin/lib/app/admin_theme.dart`
- [x] T039 Áp dụng men lam cho khung điều hướng, danh sách đơn (ngày âm, mâm cúng, con dấu, thanh chọn vàng có nút Bỏ chọn), bảng giá, nhập Excel, tạo đơn; đóng gói font Be Vietnam Pro trong `apps/admin/assets/fonts/`; cập nhật test cũ theo nhãn mới
- [x] T040 Chạy `make check`, chạy thật trên Chrome, chụp ảnh vào `specs/005-order-intake/screens/`, trình chủ dự án duyệt
- [x] T041 [US2] Màn đơn hàng bỏ tiêu đề trang; thanh lọc cùng hàng Nhập Excel, Tạo đơn; trang không cuộn, chỉ danh sách trong bảng cuộn; phân trang 20 đơn, giữ đơn đã chọn khi chuyển trang (`apps/admin/lib/features/orders/presentation/`, test `orders_page_test.dart`)

