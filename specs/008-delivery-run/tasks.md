# Tasks: Chạy chuyến giao thật

**Input**: `specs/008-delivery-run/`

**Tests**: Bắt buộc. Task test đứng trước task code và phải thấy đỏ trước khi viết code.

## Phase 1: Setup

- [X] T001 Thêm `geolocator` 14.1.x, `image_picker` 1.2.x, `flutter_local_notifications` 22.3.x, `timezone` 0.11.x vào `apps/mobile/pubspec.yaml`; khai báo quyền `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `RECEIVE_BOOT_COMPLETED` và receiver nhắc của `flutter_local_notifications` trong `apps/mobile/android/app/src/main/AndroidManifest.xml`; `flutter build apk --debug` chạy được
- [X] T002 [P] Thêm `UPLOAD_DIR` vào `backend/src/config/env.validation.ts` và `backend/.env.example`; volume `uploads` cho dịch vụ backend trong `backend/docker-compose.yml`; `uploads/` vào `.gitignore` và `backend/.dockerignore`
- [X] T003 [P] Cập nhật `docs/structure-standard.md` lên 1.7: `src/runs`, phần chạy đơn nằm trong `apps/mobile/lib/features/assigned_orders`, thư mục ảnh ngoài git

## Phase 2: Foundational

- [X] T004 Viết test schema `backend/test/run-schema.e2e-spec.ts`: trạng thái đơn mới; `late_minutes` 10–120 mặc định 30; một lượt mở mỗi nhân viên; một lượt chưa hủy mỗi đơn; không vừa tới vừa hủy; `(run_id, seq)` duy nhất; xóa lượt thì xóa điểm
- [X] T005 Thêm enum, cột và bảng theo `data-model.md` vào `backend/prisma/schema.prisma`, tạo migration `backend/prisma/migrations/<timestamp>_delivery_run/` có các chỉ mục duy nhất một phần và CHECK
- [X] T006 Viết test e2e bổ sung `backend/test/settings.e2e-spec.ts` cho `lateMinutes`: đọc mặc định 30, lưu được, ngoài 10–120 thì 400, `PUT` thiếu thì giữ giá trị cũ
- [X] T007 Sửa `backend/src/settings/` cho T006 qua
- [X] T008 Viết test bổ sung để trạng thái mới không làm hỏng Phase 3–4: `backend/test/courier-orders.e2e-spec.ts`, `backend/test/routes.e2e-spec.ts` (đơn `ON_THE_WAY`, `ARRIVED` vẫn nằm trong đơn đang giữ và trong tuyến)
- [X] T009 Sửa `backend/src/courier-orders/`, `backend/src/routes/` cho T008 qua

## Phase 3: User Story 1 - Nhân viên chạy từng đơn trên tuyến (P1)

**Independent Test**: Tuyến hai đơn; Xuất phát đơn 1, Tới nơi chụp ảnh, xác nhận km; đơn 1 "Đã tới" kèm km và ảnh; đơn 2 được gợi ý.

- [X] T010 [US1] Viết test e2e `backend/test/runs.e2e-spec.ts`: Xuất phát chuyển đơn `ON_THE_WAY` và ghi `RUN_STARTED`; gửi lại cùng id trả lượt cũ; lượt thứ hai khi đang mở thì 409 `RUN_ACTIVE`; đơn chưa `CONTACTED` thì 409; đơn người khác 404; điểm theo lô, trùng `seq` bỏ qua; lượt đã đóng (tới, hủy, đơn bị lấy lại) vẫn nhận điểm từ chính chủ lượt, người khác thì 404; Tới nơi lưu đúng một ảnh, km, chuyển `ARRIVED`, gửi lại không trùng; ảnh hỏng hoặc quá 1,5 MB thì 400; Hủy xuất phát về `CONTACTED`, ghi `RUN_CANCELLED`, gửi lại trả 200; hủy khi đã tới 409; đơn trả về kèm `run`; nhân viên không từ chối được đơn đang chạy (409)
- [X] T011 [US1] Viết `backend/src/runs/` (module, `courier-runs.controller.ts`, `runs.service.ts`, `photo-store.ts`, `dto/`), nối vào `backend/src/app.module.ts`; gắn `run` vào đơn ở `backend/src/courier-orders/`; chặn từ chối khi đang chạy
- [X] T012 [US1] Viết test e2e `backend/test/runs-reassign.e2e-spec.ts`: chia lại, bỏ chia, hủy đơn `ON_THE_WAY` thì lượt đóng với lý do đúng và điểm đã ghi còn lại; đơn `ARRIVED` chia lại hoặc bỏ chia thì nằm trong `skipped` với lý do `ARRIVED`, hủy được
- [X] T013 [US1] Gọi `RunsService.closeOpenRun` trong giao dịch chia lại, bỏ chia, hủy ở `backend/src/orders/`; chặn chia lại đơn `ARRIVED`
- [X] T014 [P] [US1] Viết test `apps/mobile/test/features/assigned_orders/data/run_queue_test.dart`: lưu thao tác theo thứ tự, gửi lần lượt, mất mạng thì giữ và thử lại, điểm cuối gửi trước Tới nơi, 409 thì bỏ thao tác và báo, không gửi trùng
- [X] T015 [US1] Viết `apps/mobile/lib/features/assigned_orders/data/run.dart`, `run_queue.dart`, `run_repository.dart` (lượt đang mở trong Hive, sống qua khởi động lại)
- [X] T016 [P] [US1] Viết test `apps/mobile/test/features/assigned_orders/presentation/controllers/run_controller_test.dart` với luồng vị trí và máy ảnh giả: Xuất phát mở luồng vị trí kèm cấu hình thông báo thường trực "Đang chạy đơn <mã> · đang ghi quãng đường"; không cho Xuất phát lượt thứ hai; Tới nơi dừng luồng; Hủy xuất phát dừng luồng và bỏ điểm; đơn bị lấy lại thì dừng luồng; đăng xuất khi đang chạy thì dừng luồng, lượt vẫn mở phía máy chủ; mở lại app có lượt mở thì mở lại luồng
- [X] T017 [US1] Viết `location_tracker.dart`, `photo_taker.dart` (giao diện + bản thật dùng geolocator, image_picker) và `presentation/controllers/run_controller.dart` trong `apps/mobile/lib/features/assigned_orders/`
- [X] T018 [P] [US1] Viết test widget `apps/mobile/test/features/assigned_orders/presentation/widgets/run_actions_test.dart`: thẻ tuyến có Xuất phát nổi bật ở đơn đầu chưa tới; Đang tới có Tới nơi và Hủy xuất phát; Đã tới có nhãn "Đã tới HH:mm · N km" và mở ảnh; hỏi mở Chỉ đường sau Xuất phát; giải thích trước khi xin quyền vị trí; chụp ảnh lỗi hoặc từ chối quyền máy ảnh thì không cho Tới nơi và giải thích cách cấp quyền; đăng xuất khi đang chạy thì hỏi lại; "Chưa đồng bộ"; màn 320 điểm chữ 1,5 lần không tràn
- [X] T019 [US1] Viết `run_actions.dart`, `arrive_sheet.dart`, `location_consent_dialog.dart` trong `apps/mobile/lib/features/assigned_orders/presentation/widgets/`, gắn vào thẻ ở `apps/mobile/lib/features/assigned_orders/presentation/screens/route_view.dart`, hỏi lại khi đăng xuất ở màn Hồ sơ, khởi tạo trong `apps/mobile/lib/main.dart`

## Phase 4: User Story 2 - Ghi km bằng GPS và sửa khi cần (P1)

**Independent Test**: Chuỗi điểm giả dài 2 km cho ra 1,8–2,2 km; sửa 2,5 km thì hiện cả hai số.

- [X] T020 [P] [US2] Viết test `apps/mobile/test/features/assigned_orders/data/track_meter_test.dart`: cộng đúng quãng đường mẫu; bỏ điểm độ chính xác kém hơn 50 m; bỏ điểm nhảy quá 120 km/h; khoảng trống trên 2 phút thì `GAP`; không có điểm thì `NONE` và km null; làm tròn 0,1 km
- [X] T021 [US2] Viết `apps/mobile/lib/features/assigned_orders/data/track_meter.dart`
- [X] T022 [US2] Viết test e2e bổ sung `backend/test/runs.e2e-spec.ts`: lưu `gpsMeters` và `editedMeters` riêng; `PATCH /me/runs/:id/km` trong ngày giao được, sau ngày giao 409 `KM_LOCKED`; `PATCH /runs/:id/km` của quản lý bắt buộc lý do, ghi `KM_EDITED`; km âm hoặc quá 500 km thì 400
- [X] T023 [US2] Viết phần sửa km ở `backend/src/runs/runs.service.ts` và `backend/src/runs/runs.controller.ts` (quản lý)
- [X] T024 [US2] Viết test widget bổ sung `run_actions_test.dart`: màn xác nhận hiện km GPS, sửa được; không có GPS thì bắt nhập km; sửa km của đơn đã tới trong ngày
- [X] T025 [US2] Viết phần còn thiếu trong `arrive_sheet.dart`, `run_controller.dart` cho T024 qua

## Phase 5: User Story 3 - Cảnh báo trễ (P2)

**Independent Test**: Ngưỡng 30, đơn hẹn bây giờ + 32 phút chưa xuất phát: sau 2 phút máy nhắc; trang quản lý "Sắp trễ"; qua giờ hẹn "Trễ".

- [X] T026 [P] [US3] Viết test `apps/mobile/test/features/assigned_orders/data/late_reminders_test.dart` với bộ hẹn giả: đặt nhắc đúng mốc giờ Việt Nam cho đơn chưa tới có giờ hẹn ở tương lai; không đặt cho đơn đã tới, không có giờ, mốc đã qua; tải lại thì hủy nhắc cũ đặt lại theo ngưỡng mới; nội dung ghi chưa xuất phát hay đang trên đường
- [X] T027 [US3] Viết `apps/mobile/lib/features/assigned_orders/data/late_reminders.dart`, gọi sau mỗi lần tải đơn trong `apps/mobile/lib/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart`, xin quyền thông báo và báo thức chính xác
- [X] T028 [US3] Viết test e2e `backend/test/late.e2e-spec.ts` với giờ giả của máy chủ: `late` là `SOON`, `LATE`, null đúng mốc; `arrivedLateMinutes`; lọc `GET /orders?late=1`; đơn không giờ không tính; đổi `lateMinutes` có hiệu lực ngay
- [X] T029 [US3] Tính `late`, `arrivedLateMinutes` và lọc `late=1` trong `backend/src/orders/` và `backend/src/routes/` (hàm dùng chung đặt trong `backend/src/orders/late.ts`)

## Phase 6: User Story 4 - Quản lý theo dõi chuyến giao (P2)

**Independent Test**: Nhân viên chạy xong một đơn; trang quản lý thấy "Đã tới 09:12 · 3,4 km", mở ảnh và vị trí chụp.

- [X] T030 [US4] Viết test e2e `backend/test/run-photo.e2e-spec.ts` (quản lý xem mọi ảnh, nhân viên chỉ ảnh lượt mình, không có ảnh thì 404) và bổ sung bảng quyền `backend/test/permission-matrix.e2e-spec.ts`, `backend/test/route-permissions.e2e-spec.ts` cho 7 route mới
- [X] T031 [US4] Viết `GET /runs/:id/photo` trong `backend/src/runs/runs.controller.ts`
- [X] T032 [P] [US4] Viết test widget bổ sung `apps/admin/test/features/orders/presentation/screens/orders_page_test.dart`: lọc Đang tới, Đã tới, Trễ; nhãn trạng thái mới, "Sắp trễ", "Trễ" và "Tới trễ N phút" trên dòng đơn
- [X] T033 [US4] Sửa `apps/admin/lib/features/orders/` cho T032 qua
- [X] T034 [P] [US4] Viết test widget bổ sung `apps/admin/test/features/staff/presentation/screens/staff_route_test.dart`: giờ xuất phát, giờ tới, "N km (GPS M km)", "Sắp trễ", "Trễ", "Tới trễ N phút", xem ảnh và mở vị trí chụp, quản lý sửa km kèm lý do
- [X] T035 [US4] Sửa `apps/admin/lib/features/staff/` cho T034 qua
- [X] T036 [P] [US4] Viết test widget bổ sung `apps/admin/test/features/settings/presentation/screens/settings_page_test.dart`: ô "Cảnh báo trễ trước giờ hẹn" 10–120, báo lỗi cạnh trường
- [X] T037 [US4] Sửa `apps/admin/lib/features/settings/` cho T036 qua

## Phase 7: Polish

- [X] T038 Viết test e2e `backend/test/retention.e2e-spec.ts`: điểm quá 30 ngày và ảnh quá 12 tháng bị xóa (file và dòng), km và mốc giờ còn
- [X] T039 Viết `backend/src/runs/retention.service.ts` chạy lúc khởi động và mỗi 24 giờ
- [X] T040 Script giả lập đường đi cho máy ảo `scripts/emulator-route.sh` (không chứa dữ liệu thật), ghi cách dùng trong `quickstart.md`
- [ ] T041 Đối chiếu từng màn mới với bộ thiết kế đã duyệt (thẻ mục Đơn lên tuyến, khuôn men lam), ghi khác biệt ở đầu `specs/008-delivery-run/verification.md`
- [ ] T042 `make check` đạt; chạy `quickstart.md` bước 1–11 trên Chrome và máy ảo (khởi động lạnh, chạy tách phiên, kiểm `mCurrentFocus` trước mỗi lần chạm), đo thời gian quản lý thấy trạng thái mới (SC-006), chụp ảnh vào `specs/008-delivery-run/screens/`
- [ ] T043 Cài APK lên máy Android thật của chủ dự án, chạy bước 12 của `quickstart.md`
- [ ] T044 Ghi `specs/008-delivery-run/verification.md`, cập nhật `README.md`, đánh dấu task, trình chủ dự án duyệt

## Dependencies

- T001–T003 trước mọi phần; T004–T009 chặn các phần sau.
- US1 (T010–T019) trước US2 vì Tới nơi cần màn xác nhận km; T020–T021 độc lập, làm song song với US1 được.
- US3 cần trạng thái mới (T005) và lượt chạy (T011) để biết đơn đã tới; phần app của US3 độc lập với phần web.
- US4 cần T011, T023, T029.
- T043 cần chủ dự án cầm máy thật.

## Parallel

- Sau T009: T014, T016, T018, T020 (test app) song song với T010 (test backend).
- Trong US4: T032, T034, T036 khác file, làm song song.

## MVP

Hết US1 và US2: nhân viên chạy được đơn với km và ảnh, hoạt động khi mất mạng. US3, US4 thêm cảnh báo và màn theo dõi cho quản lý.
