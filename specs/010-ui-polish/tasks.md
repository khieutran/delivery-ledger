# Tasks: Tối ưu cảm giác dùng app nhân viên

**Input**: Design documents from `specs/010-ui-polish/` (spec.md, plan.md, research.md, data-model.md, contracts/ui.md, quickstart.md)

**Tests**: Bắt buộc (nguyên tắc II). Mỗi task test đứng trước task code của nó và phải được thấy fail trước khi viết code. Phần Android (Gradle, Kotlin) không có khung test: kiểm bằng build và chạy thật, ghi ở task kiểm chứng.

**Organization**: Theo user story. US5 (bản cài thật) làm trước vì là điều kiện để đo US2, US3, US4 trên máy thật.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: chạy song song được (khác file, không phụ thuộc task chưa xong)
- **[Story]**: US1…US5 theo spec.md

## Path Conventions

- App nhân viên: `apps/mobile/lib/…`, test `apps/mobile/test/…`, đo `apps/mobile/integration_test/…`
- Package dùng chung: `packages/core/lib/src/…`, test `packages/core/test/…`
- Android: `apps/mobile/android/app/…`

---

## Phase 1: Setup

- [ ] T001 Thêm `integration_test: sdk: flutter` vào `dev_dependencies` trong `apps/mobile/pubspec.yaml`, chạy `flutter pub get`, xác nhận `flutter analyze` vẫn sạch
- [ ] T002 [P] Thêm thư mục `integration_test/` của app vào bảng cấu trúc Flutter và tăng phiên bản lên 1.8 trong `docs/structure-standard.md`
- [ ] T003 [P] Viết `scripts/seed-perf-orders.sh <số điện thoại nhân viên>`: đăng nhập quản lý bằng mật khẩu đọc từ file (`ADMIN_PASSWORD_FILE`, không in ra), tạo 20 đơn hôm nay đã liên hệ (5 đơn có giờ hẹn trong 30 phút tới hoặc vừa qua để chớp) và 20 đơn ngày mai chưa liên hệ, chia cho nhân viên đó qua API quản lý sẵn có; tên và địa chỉ giả

---

## Phase 2: Foundational

Không có phần nền chung chặn mọi story ngoài Phase 1. Thứ tự giữa các story ghi ở mục Dependencies.

---

## Phase 3: User Story 5 - Cài bản thật để thử với máy chủ trong mạng nhà (Priority: P1)

**Goal**: Một lệnh tạo bản cài thật trỏ tới máy chủ trong mạng nhà, cài đè được; `http` chỉ được phép tới đúng máy chủ nội bộ đó.

**Independent Test**: `make apk HOST=<ip Mac>` → cài lên điện thoại, đăng nhập được; build bản thật với `http://example.com:3000` thì dừng báo lỗi (quickstart mục 1).

### Implementation for User Story 5

- [ ] T004 [US5] Trong `apps/mobile/android/app/build.gradle.kts`: đọc thuộc tính `dart-defines` (danh sách base64 cách nhau dấu phẩy), giải ra `API_BASE_URL`; viết task Gradle sinh `network_security_config.xml` vào thư mục res sinh ra (`build/generated/res/networkSecurity/<variant>/xml/`) và thêm thư mục đó vào `sourceSets` của từng biến thể: `base-config cleartextTrafficPermitted="false"`, thêm `domain-config cleartextTrafficPermitted="true"` cho đúng host khi URL là `http://` và host thuộc 192.168.0.0/16, 10.0.0.0/8, 172.16.0.0/12, `localhost`, `127.0.0.1`, `10.0.2.2`; biến thể release và profile gặp `http://` tới host khác thì `throw GradleException("Bản thật chỉ cho phép http tới máy chủ trong mạng nội bộ")`
- [ ] T005 [US5] Thêm `android:networkSecurityConfig="@xml/network_security_config"` vào thẻ `application` trong `apps/mobile/android/app/src/main/AndroidManifest.xml`; giữ `usesCleartextTraffic` của `src/debug/AndroidManifest.xml`
- [ ] T006 [US5] Thêm vào `Makefile` các lệnh `apk` và `apk-profile` (bắt buộc `HOST`, báo lỗi nếu thiếu): `flutter build apk --release|--profile --dart-define=API_BASE_URL=http://$(HOST):3000`, chép ra `~/Downloads/so-giao-hang.apk` hoặc `~/Downloads/so-giao-hang-profile.apk`, in dung lượng
- [ ] T007 [US5] Kiểm chứng: `make apk HOST=<ip>` và `make apk-profile HOST=<ip>` build được, file sinh ra chỉ chứa đúng IP; build release với `API_BASE_URL=http://example.com:3000` dừng đúng lỗi; build với `https://example.com` chạy được; cài bản thật lên máy ảo (`HOST=10.0.2.2`) đăng nhập được; ghi kết quả và dung lượng vào `specs/010-ui-polish/verification.md`

**Checkpoint**: Có bản cài thật và bản đo dùng được với máy chủ ở nhà.

---

## Phase 4: User Story 1 - Đăng nhập xong vào thẳng màn chính đã có đơn (Priority: P1) 🎯 MVP

**Goal**: Bấm Đăng nhập thì khung nhập đóng, vòng tải "Đang vào…", tải sẵn đơn hôm nay rồi mới dựng màn chính và chạy hoạt ảnh mở màn hiện có.

**Independent Test**: quickstart mục 2 (đăng nhập đúng, sai, mất mạng, giảm chuyển động, trang quản lý).

### Tests for User Story 1 (write first, must fail) ⚠️

- [ ] T008 [P] [US1] Test trong `packages/core/test/auth/login_form_test.dart`: có `onBusyChanged` thì bấm Đăng nhập báo `true` trước khi gọi `controller.login`; lỗi (`ApiException`, `ConnectionException`) báo `false`, ô mật khẩu trống, số điện thoại giữ nguyên, thông báo lỗi như cũ; không truyền callback thì nút vẫn có vòng tải như cũ
- [ ] T009 [P] [US1] Test trong `packages/core/test/auth/session_gate_test.dart`: có `prepare` thì sau khi phiên sang `signedIn` chưa dựng `signedIn` cho tới khi `prepare` hoàn thành; `prepare` ném lỗi vẫn dựng; `prepare` không xong sau 8 giây (fake async) vẫn dựng; `prepare` chỉ gọi một lần mỗi lần vào phiên; phiên `mustChangePassword` không gọi `prepare`; không truyền `prepare` thì dựng ngay như cũ
- [ ] T010 [P] [US1] Test trong `packages/core/test/intro/intro_overlay_test.dart`: khung nhập đang mở, form báo bận thì khung trượt xuống và hiện `Key('intro-loading')` với chữ "Đang vào…"; form báo hết bận (lỗi) thì khung trượt lên lại và mất vòng tải; đã đăng nhập mà `ready` là false thì không chạy hoạt ảnh ra (vẫn thấy `intro-loading`), `ready` thành true thì hoạt ảnh ra chạy tới `onFinished`; mở app khi phiên còn hạn và `ready` đến trước khi hết hoạt ảnh vào thì không bao giờ hiện `intro-loading`; giảm chuyển động thì vào thẳng
- [ ] T011 [P] [US1] Test trong `apps/mobile/test/features/assigned_orders/presentation/controllers/assigned_orders_controller_test.dart`: `isFresh(Duration(seconds: 30))` true ngay sau `refresh()` thành công, false khi chưa tải, khi lần tải lỗi (đang xem bản lưu) hoặc khi `now` lùi qua 30 giây
- [ ] T012 [P] [US1] Test trong `apps/mobile/test/features/assigned_orders/presentation/screens/assigned_orders_screen_test.dart`: controller vừa tải dưới 30 giây thì mở màn không gửi thêm yêu cầu `/me/orders`; quá 30 giây thì tải như cũ
- [ ] T013 [P] [US1] Test trong `apps/mobile/test/features/auth/presentation/widgets/auth_gate_test.dart`: `AuthGate` truyền `prepare` gọi đúng hàm tải đơn được đưa vào

### Implementation for User Story 1

- [ ] T014 [US1] `packages/core/lib/src/auth/login_form.dart`: thêm `onBusyChanged`, gọi `true` trước khi login, `false` khi lỗi; khi lỗi xóa `_password`
- [ ] T015 [US1] `packages/core/lib/src/auth/session_gate.dart`: thêm `prepare`; khi phiên sang `signedIn` chạy `prepare().timeout(8 giây)` trong try/catch, giữ cờ `_ready`; chỉ thêm `signedIn` vào Stack khi `_ready` (hoặc không có `prepare`); về `signedOut` thì đặt lại `_ready`; truyền `ready` cho `IntroOverlay`
- [ ] T016 [US1] `packages/core/lib/src/intro/intro_overlay.dart`: nhận `ready`; truyền `onBusyChanged` cho `LoginForm`, bận thì `_form.reverse()` nhưng giữ form trong cây (không đặt `_formVisible = false`), hết bận thì `_form.forward()`; thêm vòng tải `Key('intro-loading')` + "Đang vào…" trên cảnh khi bận hoặc đã đăng nhập mà chưa `ready`; `_runExit` chỉ chạy khi đã đăng nhập **và** `ready`, đợi một khung hình (`SchedulerBinding.endOfFrame`) trước khi chạy hoạt ảnh ra; nghe thay đổi `ready` qua `didUpdateWidget`
- [ ] T017 [US1] `apps/mobile/lib/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart`: thêm `isFresh(Duration within)` dựa trên giờ tải thành công gần nhất và `_now`
- [ ] T018 [US1] `apps/mobile/lib/features/assigned_orders/presentation/screens/assigned_orders_screen.dart`: trong `initState` bỏ lần tải đầu khi `_state.isFresh(const Duration(seconds: 30))`, vẫn khởi động `AutoRefresh`
- [ ] T019 [US1] `apps/mobile/lib/features/auth/presentation/widgets/auth_gate.dart` nhận và truyền `prepare`; `apps/mobile/lib/main.dart` truyền `prepare: orders.refresh`
- [ ] T020 [US1] Chạy test core và app của US1, `flutter analyze` cả `packages/core`, `apps/mobile`, `apps/admin`; chạy thử trên máy ảo (bản gỡ lỗi) các bước 1–5 quickstart mục 2, chụp màn vòng tải vào `specs/010-ui-polish/screens/`

**Checkpoint**: Đăng nhập liền mạch, trang quản lý không đổi.

---

## Phase 5: User Story 2 - Vuốt danh sách đơn mượt (Priority: P1)

**Goal**: 0 khung trễ khi vuốt 10 giây mỗi tab với 20 đơn, 5 thẻ chớp.

**Independent Test**: `make perf` trên máy thật trước và sau (quickstart mục 0 và 3).

### Đo trước khi sửa

- [ ] T021 [US2] Viết `apps/mobile/integration_test/scroll_perf_test.dart`: đọc `API_BASE_URL`, `PERF_PHONE`, `PERF_PASSWORD` từ `--dart-define`; khởi động app thật (`app.main()`), đăng nhập qua khung nhập, chờ tab Đang giao có thẻ; trong `binding.watchPerformance` vuốt tab Đang giao 10 giây (`tester.fling` lên rồi xuống lặp lại), báo cáo `tab-dang-giao`; chuyển tab Chờ liên hệ làm tương tự `tab-cho-lien-he`; thêm `apps/mobile/test_driver/integration_test.dart` (`integrationDriver` ghi kết quả ra `build/perf/`)
- [ ] T022 [US2] Thêm lệnh `perf` vào `Makefile` (bắt buộc `HOST`, `PHONE`, `PASSWORD_FILE`; đọc mật khẩu từ file vào biến, không in): `flutter drive --profile --driver=test_driver/integration_test.dart --target=integration_test/scroll_perf_test.dart --dart-define=…`, in tóm tắt số khung trễ, khung dựng/vẽ chậm nhất, 90/99%
- [ ] T023 [US2] Đo trước khi sửa trên điện thoại chủ dự án (cần anh nối `adb`): `scripts/seed-perf-orders.sh`, `make perf …`; ghi số liệu từng tab vào `specs/010-ui-polish/verification.md`. Nếu chưa nối được máy thật, đo tạm trên máy ảo, ghi rõ "máy ảo, chỉ để so sánh" và đo lại máy thật ở T035

### Tests for User Story 2 (write first, must fail) ⚠️

- [ ] T024 [P] [US2] Test trong `apps/mobile/test/features/assigned_orders/presentation/widgets/flashing_card_test.dart`: nội dung truyền vào `FlashingCard` (widget đếm số lần `build`) chỉ dựng 1 lần sau 2 giây chớp (`pump` nhiều khung), trong khi màu nền đổi; nội dung nằm trong `RepaintBoundary`; giảm chuyển động thì nền đứng yên màu `still` như cũ
- [ ] T025 [P] [US2] Test trong `apps/mobile/test/features/assigned_orders/presentation/widgets/delivery_card_test.dart`: các test hiện có vẫn đạt sau khi tách nền; thẻ có nền chớp vẫn giữ màu chữ tối và dải cảnh báo như feature 009
- [ ] T026 [P] [US2] Test trong `apps/mobile/test/features/assigned_orders/presentation/widgets/appear_once_test.dart`: lần dựng đầu hiện ngay đủ chiều cao; khi `animate: true` thì bắt đầu từ trong suốt, chiều cao 0, sau 200 ms đủ; giảm chuyển động thì hiện ngay
- [ ] T027 [P] [US2] Test trong `apps/mobile/test/features/assigned_orders/presentation/screens/today_view_test.dart`: mỗi thẻ nằm trong `RepaintBoundary`; tải lại có thêm đơn mới thì chỉ thẻ đó dùng `AppearOnce(animate: true)`, các thẻ có từ trước không chạy lại hiệu ứng; vị trí cuộn giữ nguyên sau khi tải lại
- [ ] T028 [P] [US2] Test trong `apps/mobile/test/features/assigned_orders/presentation/screens/assigned_orders_screen_test.dart`: tab Chờ liên hệ với 30 đơn chỉ dựng các thẻ trong màn hình (đếm `AssignedOrderCard` ít hơn 30); đang vuốt (giữ ngón tay kéo dở) qua mốc tự tải thì không gửi `/me/orders`, thả ra thì gửi trong khoảng 1 giây; thẻ có khóa theo mã đơn

### Implementation for User Story 2

- [ ] T029 [US2] `apps/mobile/lib/features/assigned_orders/presentation/widgets/flashing_card.dart`: đổi API thành `FlashingCard({kind, child, borderRadius})`; `AnimatedBuilder(animation, child: RepaintBoundary(child: child), builder: DecoratedBox(color lerp, borderRadius, child))`; giảm chuyển động thì `DecoratedBox` màu `still`
- [ ] T030 [US2] `apps/mobile/lib/features/assigned_orders/presentation/widgets/delivery_card.dart`: thẻ nhận `background: Color?` thay cho `flashColor`; khi thẻ nằm trong `FlashingCard` thì `Material` trong suốt để nền phía sau hiện ra, giữ `InkWell`, bo góc, màu chữ như cũ; cập nhật chỗ gọi trong `apps/mobile/lib/features/assigned_orders/presentation/screens/today_view.dart` và `route_view.dart` nếu dùng
- [ ] T031 [P] [US2] Tạo `apps/mobile/lib/features/assigned_orders/presentation/widgets/appear_once.dart`: `AppearOnce({required child, required bool animate})`, khi `animate` chạy `FadeTransition` + `SizeTransition` 200 ms một lần lúc gắn vào cây; giảm chuyển động thì bỏ qua
- [ ] T032 [US2] `apps/mobile/lib/features/assigned_orders/presentation/screens/today_view.dart`: bọc mỗi thẻ `RepaintBoundary`; giữ tập mã đã thấy (lần dựng đầu ghi hết, không hiệu ứng), thẻ có mã mới bọc `AppearOnce(animate: true)`; nhận callback `onScrolling(bool)` và bọc danh sách bằng `NotificationListener<ScrollNotification>` (`ScrollStartNotification` → true, `ScrollEndNotification` → false)
- [ ] T033 [US2] `apps/mobile/lib/features/assigned_orders/presentation/screens/assigned_orders_screen.dart`: tab Chờ liên hệ chuyển sang `ListView.builder` (ô Tuyến ngày mai là phần tử đầu), mỗi thẻ có `ValueKey(order.id)`, `RepaintBoundary`, `AppearOnce` như T032; thêm cờ `_scrolling` nghe từ cả hai tab; `AutoRefresh(busy: () => _dragging || _scrolling)`
- [ ] T034 [US2] Chạy toàn bộ test app và `flutter analyze`; sửa test cũ bị ảnh hưởng do đổi API `FlashingCard`/`DeliveryCard` (không đổi điều chúng kiểm)
- [ ] T035 [US2] Đo lại trên máy thật cùng kịch bản T023 bằng bản đo (`make perf`); ghi số liệu cạnh số đo trước trong `specs/010-ui-polish/verification.md`; chưa đạt 0 khung trễ thì xem lại dòng thời gian (DevTools, bản đo) tìm khung chậm, ghi nguyên nhân và sửa trước khi sang story khác

**Checkpoint**: Vuốt hai tab đạt SC-002 trên máy thật.

---

## Phase 6: User Story 3 - Kéo đổi thứ tự có cảm giác cầm thẻ lên (Priority: P2)

**Goal**: Rung nhẹ khi bắt đầu kéo, thẻ nổi lên có bóng, thả thì hạ xuống.

**Independent Test**: quickstart mục 4.

### Tests for User Story 3 (write first, must fail) ⚠️

- [ ] T036 [P] [US3] Test trong `apps/mobile/test/features/assigned_orders/presentation/widgets/lifted_card_test.dart`: `liftedCardDecorator` với animation 0 → 1 cho `Transform.scale` từ 1,00 tới 1,03 và `Material` elevation 0 tới 8, giữ màu trong suốt để nền thẻ hiện ra; giảm chuyển động thì scale luôn 1,00, vẫn có elevation 8
- [ ] T037 [P] [US3] Test trong `apps/mobile/test/features/assigned_orders/presentation/screens/today_view_test.dart` và `route_view_test.dart`: giữ lâu thẻ chưa giao gọi `HapticFeedback.lightImpact` đúng một lần (ghi lại lời gọi kênh `SystemChannels.platform` với `HapticFeedback.vibrate`), danh sách dùng `proxyDecorator` là `liftedCardDecorator`; giữ lâu thẻ đã giao không rung; thứ tự lưu như cũ

### Implementation for User Story 3

- [ ] T038 [US3] Tạo `apps/mobile/lib/features/assigned_orders/presentation/widgets/lifted_card.dart` với `Widget liftedCardDecorator(Widget child, int index, Animation<double> animation)` theo T036, đọc giảm chuyển động từ `MediaQuery` của `context` lấy qua `Builder`
- [ ] T039 [US3] `apps/mobile/lib/features/assigned_orders/presentation/screens/today_view.dart` và `apps/mobile/lib/features/assigned_orders/presentation/screens/route_view.dart`: `proxyDecorator: liftedCardDecorator`; `onReorderStart` gọi `HapticFeedback.lightImpact()` (today_view giữ lời báo `onDragging(true)` hiện có)
- [ ] T040 [US3] Chạy test US3 và toàn bộ test app; thử trên máy ảo giữ lâu kéo thẻ ở tab Đang giao và Xem tuyến, chụp màn thẻ đang nổi vào `specs/010-ui-polish/screens/`

**Checkpoint**: Kéo thẻ có phản hồi rõ ràng, không đổi cách lưu thứ tự.

---

## Phase 7: User Story 4 - Màn hình tần số cao chạy đúng tần số (Priority: P3)

**Goal**: App chạy ở tần số cao nhất màn hình hỗ trợ.

**Independent Test**: quickstart mục 3 bước 2.

### Implementation for User Story 4

- [ ] T041 [US4] `apps/mobile/android/app/src/main/kotlin/com/tvkhieu98/sogiaohang/MainActivity.kt`: trong `onCreate` (API ≥ 23) chọn trong `display.supportedModes` chế độ cùng `physicalWidth`/`physicalHeight` với chế độ hiện tại có `refreshRate` cao nhất, gán `window.attributes.preferredDisplayModeId`; bọc try/catch, lỗi thì bỏ qua (dùng `context.display` từ API 30, `windowManager.defaultDisplay` cho bản cũ)
- [ ] T042 [US4] Kiểm chứng trên máy thật: bật "Hiện tốc độ làm mới", mở bản đo, vuốt thấy tần số cao nhất của máy; chạy lại `make perf`; ghi tần số và số khung trễ theo thời gian khung của tần số đó vào `specs/010-ui-polish/verification.md` (FR-011, US4 kịch bản 3); máy ảo 60 Hz vẫn chạy bình thường

**Checkpoint**: Tần số cao trên máy hỗ trợ, không lỗi trên máy 60 Hz.

---

## Phase 8: Polish & Cross-Cutting Concerns

- [ ] T043 [P] Cập nhật `README.md`: mục build bản thật (`make apk HOST=…`), bản đo và `make perf`, cách nối điện thoại qua `adb` không dây, lưu ý không dùng bản gỡ lỗi để đánh giá độ mượt
- [ ] T044 Chạy `make check` (6 phần đạt), rồi đi hết `specs/010-ui-polish/quickstart.md` trên máy ảo và máy thật; hoàn thiện `specs/010-ui-polish/verification.md` (bảng trước/sau, ảnh, SC-001 đến SC-006), báo rõ màn hoặc phần giao diện nào đổi so với bản đã duyệt
- [ ] T045 Build `make apk HOST=<ip>` bản cuối chép vào `~/Downloads/so-giao-hang.apk` để chủ dự án tự thử (SC-005)

---

## Dependencies & Execution Order

### Phase Dependencies

- Phase 1 → mọi phase sau (T001 cho T021; T003 cho T023).
- US5 (Phase 3) → đo của US2 (T023, T035), US3 thử máy thật, US4 (T042).
- US1 (Phase 4) độc lập với US2–US4 về code; T021 (test đo) đăng nhập qua khung nhập nên viết sau T016 để dùng đúng luồng mới, hoặc viết trước và chỉnh sau.
- US2: T021–T023 (đo trước) phải xong trước T029–T033 (sửa).
- US3 sửa cùng file `today_view.dart` với US2 → làm sau US2.
- US4 độc lập về code, chỉ cần US5 để kiểm chứng.
- Polish sau cùng.

### Within Each User Story

- Test trước, thấy fail, rồi code. Không sửa file khi `make check` đang chạy.
- Commit cuối mỗi story sau khi test và `flutter analyze` đạt.

### Parallel Opportunities

- T002, T003 song song với T001.
- US1: T008–T013 song song (khác file); T014–T016 nối tiếp trong core; T017–T019 song song với core sau khi có test.
- US2: T024–T028 song song; T031 song song với T029–T030.
- US4 (T041) làm song song với US1–US3 được vì chỉ đụng `MainActivity.kt`.

## Parallel Example: User Story 1

```text
T008 login_form_test.dart  |  T009 session_gate_test.dart  |  T010 intro_overlay_test.dart
T011 controller isFresh     |  T012 screen không tải hai lần |  T013 auth_gate_test.dart
```

## Implementation Strategy

### MVP

US5 + US1: có bản cài thật và đăng nhập liền mạch. Chỉ riêng bản cài thật đã bỏ phần lớn cảm giác giật của bản gỡ lỗi; dừng ở đây cho chủ dự án thử.

### Incremental Delivery

1. US5 → anh cài bản thật thử ngay.
2. US1 → đăng nhập liền mạch.
3. US2 → đo trước, sửa, đo sau.
4. US3 → kéo thẻ.
5. US4 → tần số cao.
6. Polish, `make check`, bản cuối.

## Notes

- Không dán mật khẩu vào lệnh hay code; đọc từ file. IP nhà chỉ truyền qua `HOST`, không ghi vào repo.
- Máy ảo không dùng để kết luận độ mượt.
