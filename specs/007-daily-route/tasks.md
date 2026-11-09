# Tasks: Tuyến giao trong ngày và chỉ đường từng chặng

**Input**: `specs/007-daily-route/`

**Tests**: Bắt buộc. Task test đứng trước task code và phải thấy đỏ trước khi viết code.

## Phase 1: Setup

- [X] T001 Sửa test backend treo (research R7): thêm `backend/test/support/db.ts` với `testPool()` đặt `connectionTimeoutMillis: 10000` và thay mọi `new Pool(...)` trong `backend/test/`; `Makefile` mục `test-backend` chờ tới khi `SELECT 1` qua cổng máy thành công (tối đa 60 giây) trước khi migrate; `backend/jest.config.ts` thêm file cài đặt bật `jest.retryTimes(1)` cho `*.e2e-spec.ts`. Kiểm bằng ba lần `make check` liền không treo
- [X] T002 Cập nhật `docs/structure-standard.md`: thêm `src/settings`, `src/routes`, `packages/core/lib/src/routes`, `apps/admin/lib/features/settings`; tăng phiên bản

## Phase 2: Foundational

- [X] T003 Viết test schema `backend/test/route-schema.e2e-spec.ts`: `company_settings` chỉ một dòng `id = 1` có sẵn sau migrate, `near_minutes` 15–240; `routes` duy nhất theo `(courier_id, day)`
- [X] T004 Thêm model CompanySettings, Route vào `backend/prisma/schema.prisma`, tạo migration `backend/prisma/migrations/<timestamp>_daily_route/` có dòng mặc định
- [X] T005 [P] Viết test `packages/core/test/routes/route_legs_test.dart`: chặng đầu từ công ty, chặng sau từ đơn trước; Sát giờ dưới ngưỡng, đúng ngưỡng thì không; Sai thứ tự giờ; đơn không giờ không cảnh báo; Cùng địa chỉ không phân biệt hoa thường và khoảng trắng thừa; tuyến một đơn
- [X] T006 [P] Viết `packages/core/lib/src/routes/route_legs.dart`, xuất qua `so_giao_hang_core.dart`

## Phase 3: User Story 4 - Cài đặt công ty và xem tuyến (P2, làm trước vì US1 cần địa chỉ công ty)

**Independent Test**: Lưu địa chỉ công ty; nhân viên đọc tuyến thấy địa chỉ đó.

- [X] T007 [US4] Viết test e2e `backend/test/settings.e2e-spec.ts`: đọc mặc định, sửa hợp lệ ghi người sửa và giờ, tên quá 120, địa chỉ ngoài 3–300, ngưỡng ngoài 15–240 đều 400
- [X] T008 [US4] Viết `backend/src/settings/` (module, controller, service, dto), nối vào `app.module.ts`
- [X] T009 [P] [US4] Viết test widget `apps/admin/test/features/settings/presentation/screens/settings_page_test.dart`: tải, sửa, lỗi cạnh trường, lưu xong báo; thanh bên có mục Cài đặt
- [X] T010 [US4] Viết `apps/admin/lib/features/settings/`, thêm mục Cài đặt vào `apps/admin/lib/app/app.dart`

## Phase 4: User Story 1 và 2 - Tuyến, chỉ đường, chốt (P1)

**Independent Test**: Ba đơn trong ngày; Chỉ đường đúng điểm đi từng chặng; kéo đổi và chốt; quản lý thấy đúng thứ tự.

- [X] T011 [US1] Viết test e2e `backend/test/routes.e2e-spec.ts`: tuyến chưa chốt xếp theo giờ, đơn không giờ cuối, cùng giờ theo số đơn; có công ty và ngưỡng; chốt lưu thứ tự; chốt sai tập đơn 409 `ROUTE_STALE`; sau chốt chia thêm đơn thì chen theo giờ và `NEEDS_RECONFIRM` kèm lý do; chia lại hoặc hủy một đơn thì đơn rời tuyến kèm lý do; đổi giờ sau chốt kèm lý do; chốt lại thì về `CONFIRMED`; đổi địa chỉ công ty sau chốt vẫn `CONFIRMED`; chỉ đơn của mình; quản lý đọc `/routes`; `day` sai dạng 400
- [X] T012 [US1] Viết `backend/src/routes/` (module, hai controller, service, dto), nối vào `app.module.ts`
- [X] T013 [US1] Bổ sung `backend/test/permission-matrix.e2e-spec.ts` và `route-permissions.e2e-spec.ts` cho 5 route mới
- [X] T014 [P] [US1] Viết test `apps/mobile/test/features/assigned_orders/data/maps_links_test.dart`: chặng đầu từ công ty, chặng sau từ đơn trước, thiếu công ty thì bỏ điểm đi, địa chỉ có quận/huyện và thành phố, mã hóa ký tự tiếng Việt và dấu `|`, chia cả tuyến thành phần tối đa 8 điểm dừng nối tiếp nhau
- [X] T015 [US1] Viết `apps/mobile/lib/features/assigned_orders/data/maps_links.dart`
- [X] T016 [P] [US1] Viết test `apps/mobile/test/features/assigned_orders/data/route_repository_test.dart`: tải tuyến, lưu bản sao, mất mạng trả bản sao, chốt gửi đúng thứ tự, 409 thì tải lại, mất mạng khi chốt báo cần mạng
- [X] T017 [US1] Viết `apps/mobile/lib/features/assigned_orders/data/route_repository.dart`
- [X] T018 [P] [US1] Viết test widget `apps/mobile/test/features/assigned_orders/presentation/screens/route_view_test.dart`: mục Theo ngày hiện tuyến đánh số, dòng chặng ghi điểm đi, nút Chỉ đường mở đúng đường link, Xem cả tuyến; kéo hoặc bấm Lên, Xuống đổi thứ tự và cập nhật chặng; Chốt tuyến; nhãn trạng thái và lý do Cần chốt lại; nhắc một lần khi chưa có địa chỉ công ty; màn 320 điểm chữ 1,5 lần không tràn
- [X] T019 [US1] Viết màn tuyến trong `apps/mobile/lib/features/assigned_orders/presentation/` theo bộ thiết kế đã duyệt, nối vào mục Theo ngày
- [X] T020 [P] [US1] Viết test widget trang quản lý `apps/admin/test/features/staff/presentation/screens/staff_route_test.dart`: nút Xem tuyến trên dòng nhân viên, chọn ngày, thấy thứ tự, trạng thái, cảnh báo
- [X] T021 [US1] Viết màn tuyến của nhân viên trong `apps/admin/lib/features/staff/presentation/`

## Phase 5: User Story 3 - Cảnh báo sát giờ (P2)

**Independent Test**: Hai đơn 9:00 và 9:40, ngưỡng 60: có cảnh báo và Từ chối với lý do gợi ý.

- [X] T022 [P] [US3] Viết test widget bổ sung `route_view_test.dart`: cảnh báo Sát giờ, Sai thứ tự giờ, Cùng địa chỉ trên dòng chặng; bấm Từ chối trên cảnh báo mở hộp từ chối có lý do gợi ý "Sát giờ đơn <mã>", sửa được
- [X] T023 [US3] Viết dòng chặng có cảnh báo và nối luồng từ chối có lý do gợi ý trong `apps/mobile/lib/features/assigned_orders/presentation/widgets/`

## Phase 6: Polish

- [X] T024 Đối chiếu từng màn mới với bộ thiết kế đã duyệt (`specs/004-courier-screens/screens/` cho app, giao diện men lam cho web), ghi khác biệt ở đầu `verification.md`
- [X] T025 `make check` đạt ba lần liền; build web, khởi động lại server 8090
- [X] T026 Chạy `quickstart.md` từ bước 1 tới 10 trên Chrome và máy ảo Android có Google Maps (khởi động lạnh, máy ảo chạy tách phiên, kiểm tra `mCurrentFocus` trước mỗi lần chạm), chụp ảnh vào `specs/007-daily-route/screens/`
- [X] T027 Ghi `specs/007-daily-route/verification.md`, cập nhật `README.md`, đánh dấu task, trình chủ dự án duyệt

## Phase 7: Điều chỉnh luồng sau lần chạy thử đầu (US5, FR-015 tới FR-020)

**Independent Test**: Ba đơn chờ cùng ngày A, B, C; Maps ở A đi từ công ty; Đã liên hệ A thì A là đơn 1 ở Đơn lên tuyến và Maps ở B đi từ A.

- [X] T028 [US5] Sửa test `backend/test/routes.e2e-spec.ts`: tuyến chỉ có đơn `CONTACTED`; chưa chốt xếp theo lúc đồng ý; đã chốt thì đơn đồng ý sau nối cuối; đơn `ASSIGNED` không vào tuyến; quản lý đọc `/routes` cũng vậy
- [X] T029 [US5] Sửa `backend/src/routes/routes.service.ts` theo data-model mới
- [X] T030 [P] [US5] Test và code `apps/mobile/lib/features/assigned_orders/data/route_origins.dart`: điểm đi cho thẻ chờ theo ngày (đơn cuối tuyến cùng ngày, gồm đơn Đã liên hệ chưa đồng bộ; không có thì công ty; không có công ty thì bỏ)
- [X] T031 [US5] Test widget thẻ chờ: icon điện thoại xanh lá thay chữ "Đã chia", nút Maps ngay dưới mở đúng chặng, đáy có Từ chối và Đã liên hệ; Đã liên hệ ghi Đã gọi được qua hàng chờ (cả khi mất mạng) và đơn rời mục chờ; Maps thẻ kế tiếp đổi điểm đi; màn 320 điểm chữ 1,5 lần không tràn
- [X] T032 [US5] Viết lại `assigned_order_card.dart` thành một khuôn thẻ dùng cho cả hai mục (biến thể chờ và biến thể tuyến), nối vào `assigned_orders_screen.dart`
- [X] T033 [US5] Test và code mục "Đơn lên tuyến": đổi tên mục, thẻ cùng khuôn khác màu có số thứ tự, Maps là chặng từ đơn trước, dòng khoảng cách giờ và cảnh báo nằm trong thẻ; đơn Đã liên hệ chưa đồng bộ hiện ở cuối kèm "Chưa đồng bộ"; giữ Lên, Xuống, kéo, Chốt tuyến, Xem cả tuyến
- [X] T034 Trang quản lý: tuyến của nhân viên chỉ gồm đơn đã liên hệ (sửa test `staff_route_test.dart` nếu cần)
- [X] T035 `make check`, build, chạy lại `quickstart.md` (bản điều chỉnh) trên Chrome và máy ảo, chụp ảnh, cập nhật `verification.md`, README

## Dependencies

- T001, T002 trước mọi phần; T003–T006 chặn các phần sau.
- US4 (T007–T010) trước US1 vì tuyến cần cài đặt công ty.
- T011–T013 trước T016–T021; T014–T015 độc lập.
- US3 sau US1.
- Phase 7 sau Phase 6; T028–T029 trước T030–T034.

## MVP

Hết Phase 4 (US1, US2): nhân viên có tuyến, chỉ đường từng chặng và chốt tuyến.
