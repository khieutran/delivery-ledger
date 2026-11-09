# Tasks: Chia đơn và nhân viên nhận đơn

**Input**: `specs/006-order-assignment/`

**Tests**: Bắt buộc. Task test đứng trước task code và phải thấy đỏ trước khi viết code.

**Phân công**: task ghi **(Codex)** do Codex làm trong worktree riêng, chỉ dựa vào `contracts/api.md`; còn lại Claude làm. Claude rà và gộp phần của Codex.

## Phase 1: Setup

- [x] T001 Thêm `google-auth-library` 11.3.3 vào `backend/package.json`; thêm `firebase_core` 5.1.0, `firebase_messaging` 17.0.1 vào `apps/mobile/pubspec.yaml`; chạy `npm install` và `flutter pub get`
- [x] T002 Gắn `backend/secrets/` chỉ đọc vào container, thêm `PUSH_DRIVER`, `FIREBASE_CREDENTIALS_FILE` vào `backend/docker-compose.yml`, `backend/.env.example`; đọc và kiểm tra trong `backend/src/config/`
- [x] T003 Cập nhật `docs/structure-standard.md`: thêm `src/courier-orders`, `src/notifications`, `src/devices`, `apps/mobile/lib/features/assigned_orders`, `features/push`; bỏ mục 9 và mục 10 về phần đóng băng sau khi xóa; tăng phiên bản

## Phase 2: Foundational

- [x] T004 Viết test schema `backend/test/assignment-schema.e2e-spec.ts`: enum trạng thái mới, CHECK `NEW` không có người giữ và `ASSIGNED`/`CONTACTED` phải có, `failed_contact_count >= 0`, `order_events.client_id` duy nhất, `devices.token` duy nhất, xóa phiên thì xóa thiết bị
- [x] T005 Thêm vào `backend/prisma/schema.prisma` các cột của `orders`, model OrderEvent, Device, Notification và các enum theo `data-model.md`; tạo migration `backend/prisma/migrations/<timestamp>_order_assignment/`
- [x] T006 Viết test `backend/src/notifications/messages.spec.ts`: tiêu đề, nội dung, `data.route` của bốn loại thông báo theo `contracts/api.md`, gộp tối đa 3 quận
- [x] T007 Viết `backend/src/notifications/messages.ts`
- [x] T008 Viết test e2e `backend/test/notifications.e2e-spec.ts` với `PUSH_DRIVER=fake`: `enqueue` trong transaction tạo dòng `PENDING`, sau commit thành `FAKE`; transaction lỗi thì không có dòng nào; người nhận không có thiết bị ghi `FAILED` với lý do; dòng `PENDING` cũ được gửi lại khi khởi động
- [x] T009 Viết test `backend/src/notifications/fcm.sender.spec.ts` với `fetch` giả: đúng URL, đúng thân tin, token chết (`UNREGISTERED`) bị xóa khỏi `devices`, lỗi mạng ghi `FAILED`
- [x] T010 Viết `backend/src/notifications/` gồm `push-sender.ts`, `fake.sender.ts`, `fcm.sender.ts`, `notifications.service.ts`, `notifications.module.ts`; nối vào `app.module.ts`
- [x] T011 Viết test e2e `backend/test/devices.e2e-spec.ts`: đăng ký token, đăng ký lại token đã có thì chuyển sang phiên mới, xóa token, đăng xuất hoặc khóa tài khoản hoặc đặt lại mật khẩu thì thiết bị của phiên bị xóa
- [x] T012 Viết `backend/src/devices/` (route `/me/devices`) và nối việc xóa thiết bị vào chỗ thu hồi phiên trong `backend/src/auth/session.service.ts`

## Phase 3: User Story 1 - Quản lý chia đơn (P1) 🎯 MVP

**Independent Test**: Lọc Thủ Đức ngày 12/11, chọn hết, chia cho một nhân viên; mọi đơn hiện tên nhân viên và Đã chia.

- [x] T013 [US1] Viết test e2e `backend/test/assignment.e2e-spec.ts`: chia nhiều đơn; bỏ qua đơn hủy và đơn không có; chia cho đúng người đang giữ thì `unchanged` và không có thông báo; chia lại đặt `failed_contact_count = 0`; bỏ chia về `NEW`; người nhận bị khóa hoặc là quản lý trả 400; một thông báo `ORDERS_ASSIGNED` cho mỗi lần chia; người bị lấy đơn nhận `ORDER_UNASSIGNED`; lịch sử đúng loại và người; 200 đơn dưới 1 giây; `GET /orders/assignees` đếm đúng theo ngày
- [x] T014 [US1] Viết `backend/src/orders/assignment.service.ts`, `order-events.ts`, `dto/assign-input.dto.ts`, route `GET /orders/assignees`, `POST /orders/assign`, `POST /orders/unassign` trong `orders.controller.ts`
- [x] T015 [US1] Viết test e2e bổ sung `backend/test/orders-list.e2e-spec.ts` và `orders-write.e2e-spec.ts`: lọc `status=ASSIGNED|CONTACTED`, `assignee=<id>` và `assignee=none`; phản hồi có `assignee`, `failedContactCount`; sửa được đơn đã chia; đổi ngày, giờ hoặc địa chỉ đơn đã chia tạo `DETAILS_CHANGED` và `ORDER_CHANGED`; sửa trường khác không gửi; hủy đơn đã chia gửi `ORDER_CANCELLED`
- [x] T016 [US1] Sửa `backend/src/orders/orders.service.ts`, `dto/order-query.dto.ts`, `dto/order-response.dto.ts` theo T015
- [x] T017 [P] [US1] Viết test widget `apps/admin/test/features/orders/presentation/widgets/assign_dialog_test.dart` và bổ sung `orders_page_test.dart`: thanh vàng có nút Chia cho nhân viên và Bỏ chia; hộp chọn chỉ có nhân viên hoạt động kèm số đơn; cảnh báo ngày đã qua; báo số đơn bị bỏ qua; chia xong bỏ chọn và tải lại
- [x] T018 [US1] Viết `apps/admin/lib/features/orders/data/assignment_repository.dart`, `presentation/widgets/assign_dialog.dart`, nối vào `orders_page.dart` và `orders_controller.dart`

## Phase 4: User Story 5 - Phân quyền đơn được chia (P1)

**Independent Test**: Gọi mọi route mới bằng sai vai trò đều bị từ chối.

- [x] T019 [US5] Bổ sung `backend/test/permission-matrix.e2e-spec.ts` và `route-permissions.e2e-spec.ts` cho 8 route mới: route quản lý từ chối nhân viên, route `/me/*` từ chối quản lý, chưa đăng nhập 401, mật khẩu tạm 403
- [x] T020 [US5] Viết test e2e `backend/test/courier-orders-access.e2e-spec.ts`: nhân viên A đọc hoặc ghi liên hệ đơn của B, đơn chưa chia, đơn đã chuyển cho B đều 404; phản hồi của nhân viên không có `priceVnd`

## Phase 5: User Story 2 - Nhân viên nhận đơn (P1)

**Independent Test**: Chia hai đơn, máy nhân viên nhận một thông báo, mở app thấy đúng hai đơn; bỏ chia một đơn, máy báo và đơn biến mất.

- [x] T021 [US2] Viết test e2e `backend/test/courier-orders.e2e-spec.ts`: `GET /me/orders` chỉ trả đơn `ASSIGNED`/`CONTACTED` của mình trong khoảng ngày, mặc định hôm nay tới 30 ngày, kèm hàng hóa, liên hệ, `serverTime`; `GET /me/orders/:id`
- [x] T022 [US2] Viết `backend/src/courier-orders/` gồm module, controller, service, `dto/courier-order.dto.ts`; nối vào `app.module.ts`
- [x] T023 [P] [US2] Viết test `apps/mobile/test/features/assigned_orders/data/courier_orders_repository_test.dart`: tải đơn, lưu bản sao Hive kèm `fetchedAt`, mất mạng trả bản sao, đơn không còn trong phản hồi thì biến khỏi bản sao, đăng xuất xóa box **(Codex)**
- [x] T024 [US2] Viết `apps/mobile/lib/features/assigned_orders/data/courier_order.dart`, `courier_orders_repository.dart` **(Codex)**
- [x] T025 [P] [US2] Viết test widget `apps/mobile/test/features/assigned_orders/presentation/screens/assigned_orders_screen_test.dart`: đơn theo ngày, trạng thái có chữ, kéo để làm mới, đang xem dữ liệu lúc mấy giờ khi mất mạng, trạng thái trống và lỗi, màn 320 điểm và chữ 1,5 lần không tràn **(Codex)**
- [x] T026 [US2] Viết `apps/mobile/lib/features/assigned_orders/presentation/` (screen danh sách, controller, widget thẻ đơn) **(Codex)**
- [x] T027 [P] [US2] Viết test `apps/mobile/test/features/push/push_service_test.dart` với Firebase giả: thiếu cấu hình thì bỏ qua; đăng nhập gửi token, token mới gửi lại, đăng xuất xóa token; thông báo khi app đang mở thì hiện băng và tải lại; bấm thông báo mở đúng `route`; từ chối quyền thì nhắc một lần **(Codex)**
- [x] T028 [US2] Viết `apps/mobile/lib/features/push/` và khởi tạo trong `apps/mobile/lib/main.dart` **(Codex)**
- [x] T029 [US2] Viết test `apps/mobile/test/app/home_shell_test.dart`: còn hai tab Đơn và Khác, không còn Thu nhập, thêm đơn, thanh ca **(Codex)**
- [x] T030 [US2] Sửa `apps/mobile/lib/app/home_shell.dart`, `main.dart`; xóa `apps/mobile/lib/features/orders`, `features/income`, `lib/data`, `lib/core/utils/fee_calculator.dart` và test tương ứng; `flutter analyze` sạch **(Codex)**

## Phase 6: User Story 3 - Gọi khách và ghi liên hệ (P1)

**Independent Test**: Mở đơn Đã chia, gọi khách, ghi Đã gọi được; đơn sang Đã liên hệ trên app và trang quản lý.

- [x] T031 [US3] Viết test e2e `backend/test/contacts.e2e-spec.ts`: Đã gọi được chuyển `ASSIGNED` sang `CONTACTED`; Chưa gọi được tăng `failed_contact_count`; gửi lại cùng `clientId` trả bản cũ 200, không tạo dòng mới; ghi chú quá 500 ký tự 400; đơn đã hủy 409; `recordedAt` lấy từ máy
- [x] T032 [US3] Viết route `POST /me/orders/:id/contacts` trong `backend/src/courier-orders/`
- [x] T033 [P] [US3] Viết test `apps/mobile/test/features/assigned_orders/data/contact_queue_test.dart`: lưu khi mất mạng, gửi khi có mạng đúng một lần, giữ `clientId` khi gửi lại, 404 hoặc 409 thì bỏ bản ghi và báo, đánh dấu chưa đồng bộ **(Codex)**
- [x] T034 [US3] Viết `apps/mobile/lib/features/assigned_orders/data/contact_queue.dart` **(Codex)**
- [x] T035 [P] [US3] Viết test widget `apps/mobile/test/features/assigned_orders/presentation/screens/assigned_order_detail_screen_test.dart`: đủ trường FR-012 gồm ngày âm, không có giá bán; nhiều số điện thoại thì chọn số; ghi Đã gọi được, Chưa gọi được kèm ghi chú; lịch sử liên hệ; nhãn chưa đồng bộ **(Codex)**
- [x] T036 [US3] Viết màn chi tiết và hộp ghi liên hệ trong `apps/mobile/lib/features/assigned_orders/presentation/` **(Codex)**

## Phase 7: User Story 4 - Quản lý theo dõi liên hệ (P2)

**Independent Test**: Có đơn Mới, Đã chia chưa gọi được 2 lần, Đã liên hệ; cột trạng thái, tên nhân viên và lịch sử hiện đúng.

- [x] T037 [US4] Viết test e2e bổ sung `backend/test/orders-list.e2e-spec.ts`: `GET /orders/:id` trả `events` mới nhất trước với đủ người, loại, ghi chú
- [x] T038 [US4] Thêm `events` vào `orders.service.ts`, `dto/order-event.dto.ts`
- [x] T039 [P] [US4] Viết test widget bổ sung `apps/admin/test/features/orders/presentation/screens/orders_page_test.dart` và `order_form_page_test.dart`: con dấu Mới, Chia, Gọi, Hủy có chữ; cột người nhận; "Chưa gọi được 2"; lọc theo nhân viên và Chưa chia; lịch sử trong màn đơn
- [x] T040 [US4] Sửa `apps/admin/lib/features/orders/data/order_models.dart`, `presentation/widgets/order_labels.dart`, `orders_table.dart`, `orders_filter_bar.dart`, viết `widgets/order_history.dart`, nối vào `order_form_page.dart`

## Phase 7b: User Story 6 - Nhân viên từ chối đơn, màn Chờ liên hệ (P1)

Bổ sung ngày 2026-11-09 theo luồng nghiệp vụ chủ dự án chốt: quản lý chia trước một ngày, nhân viên gọi khách từ màn Chờ liên hệ, từ chối đơn không nhận nổi kèm lý do bắt buộc, quản lý thấy dấu "Bị trả về".

**Independent Test**: Nhân viên từ chối một đơn với lý do; đơn biến khỏi app, trang quản lý thấy dấu "Bị trả về" kèm lý do, lọc được và chia lại được.

- [x] T045 [US6] Viết test schema bổ sung `backend/test/assignment-schema.e2e-spec.ts`: enum `REJECTED`, CHECK `returned_by_id` chỉ có khi `NEW`; thêm cột và migration `backend/prisma/migrations/<timestamp>_order_reject/`
- [x] T046 [US6] Viết test e2e `backend/test/courier-reject.e2e-spec.ts`: từ chối đơn Đã chia và Đã liên hệ; lý do thiếu, dưới 3 hoặc quá 500 ký tự 400; đơn của người khác 404; đơn đã hủy 409; đơn về `NEW`, bỏ người giữ, đặt lại số lần chưa gọi được, có `returned` và lịch sử `REJECTED`; chia lại hoặc hủy thì xóa `returned`; `GET /orders?returned=true`; bảng quyền thêm route
- [x] T047 [US6] Viết route `POST /me/orders/:id/reject` trong `backend/src/courier-orders/`, thêm `returned` vào `orders.service.ts` và `dto/order-response.dto.ts`, lọc `returned` trong `dto/order-query.dto.ts`, xóa `returned_*` khi chia và hủy trong `assignment.service.ts`, `orders.service.ts`
- [x] T048 [P] [US6] Viết test widget trang quản lý: dấu "Bị trả về" có lý do và người trả trên bảng đơn, bộ lọc "Bị trả về", lịch sử ghi "từ chối" trong `apps/admin/test/features/orders/presentation/`
- [x] T049 [US6] Sửa `apps/admin/lib/features/orders/` (model, bảng, bộ lọc, lịch sử) theo T048
- [x] T050 [P] [US6] Viết test app nhân viên: hộp Từ chối bắt buộc lý do 3–500 ký tự; gửi xong đơn biến khỏi danh sách; mất mạng thì báo cần có mạng và không đổi gì; 404 hoặc 409 thì bỏ đơn; màn Giao Hàng có hai mục Chờ liên hệ và Theo ngày, Chờ liên hệ sắp sát ngày nhất lên đầu, có nút Gọi và Từ chối trên thẻ, Theo ngày mặc định ngày mai; trong `apps/mobile/test/features/assigned_orders/`
- [x] T051 [US6] Viết `apps/mobile/lib/features/assigned_orders/` phần từ chối (repository, hộp lý do) và bố trí lại màn Giao Hàng theo FR-023, giữ đúng bộ thiết kế đã duyệt ở `specs/004-courier-screens/screens/`
- [x] T052 Đối chiếu từng màn app nhân viên với ảnh thiết kế đã duyệt, ghi các khác biệt có chủ đích (phần tạm ẩn theo FR-018) vào `verification.md`

## Phase 8: Polish

- [x] T041 Rà phần của Codex: đúng hợp đồng API, đúng chuẩn cấu trúc, không file quá 500 dòng; chạy `flutter test` app nhân viên
- [x] T042 `make check` đạt; build web, khởi động lại server 8090
- [x] T043 Chạy `quickstart.md` từ bước 1 tới 10 (thêm bước từ chối đơn) trên Chrome và máy ảo Android (khởi động lạnh, kiểm tra `mCurrentFocus` trước mỗi lần chạm), đo thời gian thông báo tới máy, chụp ảnh vào `specs/006-order-assignment/screens/`
- [x] T044 Ghi `specs/006-order-assignment/verification.md`, cập nhật `README.md`, đánh dấu task, trình chủ dự án duyệt

## Dependencies

- Phase 1, 2 chặn mọi phần sau.
- US1 (T013–T018) chặn US4.
- US5 chạy sau khi các route của US1, US2, US3 có mặt (T019 cần đủ route).
- Phần Codex (T023–T030, T033–T036) chỉ cần `contracts/api.md`, chạy song song với T004–T022 của Claude.
- T043 cần cả hai nhánh việc đã gộp.

## Parallel

- Claude: T004 → T012 → US1 backend → US2, US3 backend → US4 → trang quản lý.
- Codex cùng lúc: T023 → T030 → T033 → T036.

## MVP

Hết Phase 3 (US1): quản lý chia được đơn và thấy người nhận. Luồng đầy đủ của Phase 3 cần thêm US2 và US3.
