# Tasks: Màn Giao Hàng mới của app nhân viên

**Input**: `specs/009-courier-home/` (spec, plan, research, data-model, contracts/ui.md, quickstart, mock/)
**Tests**: TDD. Mỗi task code có task test đứng trước; chạy test thấy đỏ rồi mới viết code. Test widget dùng `settle()` như Phase 5 (Hive chạy bất đồng bộ thật).

Đường dẫn viết tắt: `lib/` = `apps/mobile/lib/features/assigned_orders/`, `test/` = `apps/mobile/test/features/assigned_orders/`.

## Phase 1: Setup

- [X] T001 Cập nhật `docs/structure-standard.md` nếu cần cho các file mới (`late_level.dart`, `minute_ticker.dart`, `auto_refresh.dart`, `today_view.dart`, `delivery_card.dart`, `flashing_card.dart`, `upcoming_routes.dart`)

## Phase 2: Foundational (chặn mọi user story)

- [X] T002 [P] Test `lateLevel()` các mốc: không giờ hẹn, đã tới, còn xa hơn ngưỡng, đúng mốc T − ngưỡng, còn 9 phút 10 giây → "Còn 10 phút", đúng giờ hẹn → Trễ 1 phút, trễ 10 phút 40 giây → Trễ 10 phút, giờ Việt Nam khi máy để múi giờ khác, trạng thái tính kèm lượt chạy trên máy, trong `apps/mobile/test/features/assigned_orders/data/late_level_test.dart`
- [X] T003 Viết `lateLevel()` và `LateLevel` theo data-model trong `apps/mobile/lib/features/assigned_orders/data/late_level.dart`
- [X] T004 [P] Test `MinuteTicker` bằng `fakeAsync`: báo lần đầu ở đầu phút kế tiếp rồi mỗi 60 giây, `dispose` thì dừng, trong `apps/mobile/test/features/assigned_orders/presentation/controllers/minute_ticker_test.dart`
- [X] T005 Viết `MinuteTicker` (nhận hàm `now`) trong `apps/mobile/lib/features/assigned_orders/presentation/controllers/minute_ticker.dart`
- [X] T006 [P] Test màu: chữ mực đạt 4,5:1 trên cả hai đầu màu chớp vàng, đỏ và màu đứng yên; chữ dải cảnh báo đạt 4,5:1; nhãn đã giao đạt 4,5:1, trong `apps/mobile/test/app/app_theme_test.dart`
- [X] T007 Thêm màu cảnh báo và nhãn đã giao (`WarningColors`, research R2) trong `apps/mobile/lib/app/app_theme.dart`
- [X] T008 Test `DeliveryCard`: ba tầng; giờ có mặt góc phải ("Chưa hẹn giờ" khi không có); trạng thái Chờ giao, Đang giao · xuất phát HH:mm, nhãn ✓ Đã giao HH:mm · N km; màu nền theo `OrderStatusStyle`; hàng nút Gọi, Chỉ đường, Xuất phát (đặc hoặc viền theo tham số) hoặc Tới nơi với khóa trong contracts/ui.md; thẻ đã giao không có hàng nút; không có chữ "Từ", nút Lên, Xuống, tay kéo; "Chưa đồng bộ"; chế độ không nút chính cho Xem tuyến; màn 320 điểm chữ 1,5 lần không tràn và nút Chỉ đường thu còn icon có nhãn ngữ nghĩa, trong `apps/mobile/test/features/assigned_orders/presentation/widgets/delivery_card_test.dart`
- [X] T009 Viết `DeliveryCard`; tách nút chính và luồng Xuất phát, Tới nơi, mở Chỉ đường khỏi `RunActions` để thẻ và chi tiết dùng chung (giữ test `run_actions_test.dart` xanh hoặc chuyển sang thẻ mới), trong `apps/mobile/lib/features/assigned_orders/presentation/widgets/delivery_card.dart` và `apps/mobile/lib/features/assigned_orders/presentation/widgets/run_actions.dart`

**Checkpoint**: logic trễ, đồng hồ phút, màu và thẻ có test xanh.

## Phase 3: User Story 1 - Mở app thấy ngay đơn giao hôm nay (P1) 🎯 MVP

**Goal**: Tab Đang giao hôm nay mở mặc định, thẻ mới, số trên đầu theo tab.
**Independent Test**: spec US1 (5 đơn hôm nay, số 4 · 1 · 0, thẻ đúng màu, thẻ đã giao không có nút).

- [X] T010 [P] [US1] Test controller: `today` trả tuyến hôm nay theo giờ Việt Nam, tính lại "hôm nay" ở mỗi lần tải (app mở qua nửa đêm thì lần tải kế tiếp sang ngày mới); đơn đã tới xếp đầu theo giờ tới, đơn chưa tới giữ thứ tự tuyến (tới đơn 3 trước đơn 2 thì đơn 3 lên đầu); ghép đơn Đang tới có ngày hẹn trước hôm nay (từ máy chủ hoặc lượt đang mở trên máy) lên đầu; `headerCounts` cho Đang giao (Chờ giao gồm đang chạy, Đã giao, Trễ theo `lateLevel`) và cho Chờ liên hệ (nhãn Chờ liên hệ thay Đã chia), trong `apps/mobile/test/features/assigned_orders/presentation/controllers/assigned_orders_controller_test.dart`
- [X] T011 [US1] Viết `today` (đã tới đứng đầu theo giờ tới), `headerCounts`, tải tuyến hôm nay cùng lần tải đơn, trong `apps/mobile/lib/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart`
- [X] T012 [P] [US1] Test `TodayView`: dòng ngày dương và âm lịch kèm nút Cả tuyến; thẻ theo thứ tự tuyến có số; đơn quá hạn từ hôm trước trên cùng, không số, ghi ngày hẹn; Xuất phát đặc ở đơn chưa tới đầu tiên khi không có lượt đang chạy, các đơn khác viền; trống thì "Hôm nay chưa có đơn giao" và nút sang tab Chờ liên hệ, trong `apps/mobile/test/features/assigned_orders/presentation/screens/today_view_test.dart`
- [X] T013 [US1] Viết `TodayView` trong `apps/mobile/lib/features/assigned_orders/presentation/screens/today_view.dart`
- [X] T014 [P] [US1] Test màn Giao Hàng: mở vào tab Đang giao; thứ tự tab Đang giao (N) rồi Chờ liên hệ (N); số trên đầu đổi theo tab, ô Trễ chữ đỏ khi > 0; không có ô chọn ngày ở tab Đang giao; quay lại màn thì về Đang giao; sửa các test cũ mặc định ngày mai, trong `apps/mobile/test/features/assigned_orders/presentation/screens/assigned_orders_screen_test.dart`
- [X] T015 [US1] Viết hai tab mới và số theo tab trong `apps/mobile/lib/features/assigned_orders/presentation/screens/assigned_orders_screen.dart` và `apps/mobile/lib/features/assigned_orders/presentation/widgets/orders_header.dart`

**Checkpoint**: MVP, mở app thấy đơn hôm nay đúng thiết kế.

## Phase 4: User Story 2 - Gần trễ, trễ (P1)

**Goal**: Thẻ chớp vàng hoặc đỏ kèm số phút, tự chuyển khi qua giờ hẹn.
**Independent Test**: spec US2.

- [X] T016 [P] [US2] Test `FlashingCard`: dải `late-banner-<id>` "Gần trễ" ··· "Còn N phút" và "Trễ giờ" ··· "Trễ N phút" ở hai đầu; nền đổi giữa hai màu sau 300 ms và 600 ms; `disableAnimations` thì nền đứng yên màu giữa; không cảnh báo thì không có dải và không có animation; chữ thẻ chuyển màu mực, trong `apps/mobile/test/features/assigned_orders/presentation/widgets/flashing_card_test.dart`
- [X] T017 [US2] Viết `FlashingCard` và dùng trong `DeliveryCard`, trong `apps/mobile/lib/features/assigned_orders/presentation/widgets/flashing_card.dart`
- [X] T018 [P] [US2] Test tab Đang giao với đồng hồ giả: thẻ +10 phút "Còn 10 phút", qua 1 phút "Còn 9 phút"; qua giờ hẹn tự thành "Trễ 1 phút" và số Trễ trên đầu tăng 1, không cần tải lại, trong `apps/mobile/test/features/assigned_orders/presentation/screens/today_view_test.dart`
- [X] T019 [US2] Nối `MinuteTicker` vào màn Giao Hàng để dựng lại thẻ và số trên đầu mỗi phút, trong `apps/mobile/lib/features/assigned_orders/presentation/screens/assigned_orders_screen.dart` và `apps/mobile/lib/features/assigned_orders/presentation/screens/today_view.dart`

## Phase 5: User Story 3 - Chi tiết đơn, giữ lâu kéo (P2)

**Goal**: Bấm thẻ mở chi tiết có thao tác theo trạng thái; giữ lâu kéo đổi thứ tự, lưu lên máy chủ, chịu mất mạng.
**Independent Test**: spec US3.

- [X] T020 [P] [US3] Test chi tiết đơn: đang chạy có Hủy xuất phát (hỏi lại như Phase 5); đã tới có Xem ảnh và Sửa km; đơn chưa tới có `move-up` Đưa lên trước, `move-down` Đưa xuống sau (ẩn hoặc tắt ở đầu, cuối danh sách đơn chưa tới), dùng được cho cả đơn hôm nay và đơn trong màn Xem tuyến của ngày tới, trong `apps/mobile/test/features/assigned_orders/presentation/screens/assigned_order_detail_screen_test.dart`
- [X] T021 [US3] Viết các thao tác trên (Đưa lên, xuống gọi lưu thứ tự của đúng ngày đơn đó) trong `apps/mobile/lib/features/assigned_orders/presentation/screens/assigned_order_detail_screen.dart`
- [X] T022 [P] [US3] Test `RouteRepository.saveOrder(day, ids)`: có mạng gửi `POST /me/route/confirm` và xóa thứ tự chờ; mất mạng giữ `pendingOrder:<day>` và `load(day)` trả tuyến theo thứ tự chờ; `flushPending()` gửi lại khi có mạng; `ROUTE_STALE` thì tải lại, giữ thứ tự tương đối, đơn mới nối cuối, gửi lại một lần; đăng xuất xóa, trong `apps/mobile/test/features/assigned_orders/data/route_repository_test.dart`
- [X] T023 [US3] Viết `saveOrder` (đơn đã tới luôn đứng đầu danh sách gửi), `flushPending` và áp thứ tự chờ khi đọc, trong `apps/mobile/lib/features/assigned_orders/data/route_repository.dart`
- [X] T024 [P] [US3] Test `TodayView` kéo: chạm nhanh mở chi tiết; giữ 0,5 giây rồi kéo đổi thứ tự và gọi lưu; lướt nhanh chỉ cuộn; thẻ đã giao không nhấc được và không thả lên trên thẻ đã giao; ngữ nghĩa có "Đưa lên trước", "Đưa xuống sau"; số thứ tự cập nhật, trong `apps/mobile/test/features/assigned_orders/presentation/screens/today_view_test.dart`
- [X] T025 [US3] Viết kéo bằng `ReorderableDelayedDragStartListener`, `reorderToday()` trong controller, mở chi tiết khi chạm, trong `apps/mobile/lib/features/assigned_orders/presentation/screens/today_view.dart` và `apps/mobile/lib/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart`

## Phase 6: User Story 4 - Chốt tuyến ngày mai ở tab Chờ liên hệ (P2)

**Goal**: Ô Tuyến ngày mai, dòng các ngày sau, màn Xem tuyến có cảnh báo và Chốt tuyến.
**Independent Test**: spec US4.

- [X] T026 [P] [US4] Test controller `upcoming`: gom đơn Đã liên hệ có ngày hẹn sau hôm nay theo ngày, gần trước; tải tuyến từng ngày và dùng bản lưu khi mất mạng; Đã liên hệ thêm một đơn ngày mai thì ngày mai thành Cần chốt lại sau lần tải, trong `apps/mobile/test/features/assigned_orders/presentation/controllers/assigned_orders_controller_test.dart`
- [X] T027 [US4] Viết `upcoming` trong `apps/mobile/lib/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart`
- [X] T028 [P] [US4] Test `UpcomingRoutes`: ô `upcoming-tomorrow` ghi ngày, số đơn, Chưa chốt hoặc ✓ Đã chốt HH:mm hoặc Cần chốt lại kèm lý do; `route-confirm` chỉ khi chưa chốt hoặc cần chốt lại, mất mạng thì báo cần mạng; `route-open-<day>` mở Xem tuyến; dòng `upcoming-<day>` cho ngày sau; không có đơn ngày mai thì không có ô, trong `apps/mobile/test/features/assigned_orders/presentation/widgets/upcoming_routes_test.dart`
- [X] T029 [US4] Viết `UpcomingRoutes` và đặt đầu tab Chờ liên hệ, trong `apps/mobile/lib/features/assigned_orders/presentation/widgets/upcoming_routes.dart` và `apps/mobile/lib/features/assigned_orders/presentation/screens/assigned_orders_screen.dart`
- [X] T030 [P] [US4] Sửa test Xem tuyến: thẻ `DeliveryCard` không nút chính; dòng chặng chỉ khi có cảnh báo Sát giờ, Sai thứ tự giờ, nút từ chối gợi ý lý do vẫn chạy; không còn nút Lên, Xuống, tay kéo; giữ lâu kéo đổi thứ tự và tuyến thành Cần chốt lại "Bạn vừa đổi thứ tự"; `route-confirm` ở cuối, trong `apps/mobile/test/features/assigned_orders/presentation/screens/route_view_test.dart`
- [X] T031 [US4] Đổi `RouteView` thành màn Xem tuyến theo research R9 trong `apps/mobile/lib/features/assigned_orders/presentation/screens/route_view.dart`

## Phase 7: User Story 5 - Kéo xuống để làm mới, tự tải lại (P3)

**Goal**: Bỏ nút làm mới; kéo để làm mới; tự tải lại 2 phút, 10 giây khi mất mạng, dừng khi ở nền.
**Independent Test**: spec US5.

- [X] T032 [P] [US5] Test `AutoRefresh` bằng `fakeAsync`: lần tải thành công hẹn 2 phút; lỗi mạng hẹn 10 giây; ở nền không tải; trở lại thì tải ngay; đang kéo thẻ thì hoãn tới khi thả, trong `apps/mobile/test/features/assigned_orders/presentation/controllers/auto_refresh_test.dart`
- [X] T033 [US5] Viết `AutoRefresh` (nhận hàm tải, trạng thái lần tải, `AppLifecycleListener`) trong `apps/mobile/lib/features/assigned_orders/presentation/controllers/auto_refresh.dart`
- [X] T034 [P] [US5] Test màn: không có nút `Làm mới đơn`; kéo xuống ở đầu cả hai tab (kể cả khi trống) gọi tải lại; mất mạng thì báo chưa có mạng và giữ dòng bản lưu; tải thành công thì gửi thứ tự chờ (`flushPending`), trong `apps/mobile/test/features/assigned_orders/presentation/screens/assigned_orders_screen_test.dart`
- [X] T035 [US5] Bọc danh sách bằng `RefreshIndicator`, bỏ `IconButton` làm mới, nối `AutoRefresh` và `flushPending`, trong `apps/mobile/lib/features/assigned_orders/presentation/screens/assigned_orders_screen.dart`

## Phase 8: User Story 6 - Không còn thanh dưới đáy (P3)

**Goal**: Tab Đang giao không có thanh Xem cả tuyến · Chốt tuyến; Cả tuyến ở dòng ngày.
**Independent Test**: spec US6.

- [X] T036 [P] [US6] Test: tab Đang giao không có `route-confirm` và không có thanh đáy; nút Cả tuyến mở bản đồ với các đơn chưa tới của hôm nay theo thứ tự hiện tại (đi từ công ty theo FR-005 Phase 4), trong `apps/mobile/test/features/assigned_orders/presentation/screens/today_view_test.dart`
- [X] T037 [US6] Hoàn thiện nút Cả tuyến và xóa code thanh đáy cũ trong `apps/mobile/lib/features/assigned_orders/presentation/screens/today_view.dart` và `apps/mobile/lib/features/assigned_orders/presentation/screens/assigned_orders_screen.dart`

## Phase 9: Polish

- [X] T038 Xóa code không còn dùng (nút Lên, Xuống, tay kéo, dòng "Từ …" ở tab giao, `_Section.day`), `flutter analyze` sạch, trong `apps/mobile/lib/features/assigned_orders/`
- [X] T039 `make check` đạt cả 6 phần
- [ ] T040 Chạy `quickstart.md` bước 1–10 trên máy ảo (khởi động lạnh, chạy tách phiên, kiểm `mCurrentFocus` trước mỗi lần chạm) và trang quản lý trên Chrome; chụp ảnh vào `specs/009-courier-home/screens/`; đối chiếu với `mock/dang-giao.png`, ghi khác biệt và tab hoặc màn bị ẩn ở đầu `specs/009-courier-home/verification.md`
- [ ] T041 Build APK debug trỏ IP mạng nhà hiện tại của Mac, chép vào `~/Downloads/so-giao-hang-phase5.apk` cho chủ dự án cài máy thật
- [ ] T042 Ghi `specs/009-courier-home/verification.md` (gồm: SC-003, SC-006 chờ chủ dự án thử cùng nhân viên thật; mỗi lần đổi thứ tự trong ngày ghi lại giờ chốt nên trang quản lý hiện giờ chốt mới), cập nhật mục màn Giao Hàng trong `README.md`, đánh dấu task, trình chủ dự án duyệt

## Dependencies & Execution Order

- Phase 2 chặn mọi story (lateLevel, MinuteTicker, màu, DeliveryCard).
- US1 trước US2, US3, US6 (cùng `today_view.dart` và màn chính). US4 chỉ cần Phase 2 và `DeliveryCard`, làm song song với US1 được. US5 cần màn chính của US1 và `flushPending` của US3.
- Trong mỗi story: test → code; task cùng file chạy lần lượt.

## Parallel Example

```text
Phase 2: T002, T004, T006 song song (ba file test khác nhau), rồi T003, T005, T007.
US1: T010, T012, T014 song song; rồi T011 → T013 → T015.
US4: T026, T028, T030 song song với US1.
```

## Implementation Strategy

1. Phase 2 rồi US1 (MVP): chạy thử trên máy ảo, có thể đưa APK cho chủ dự án xem sớm.
2. US2 (cảnh báo) ngay sau vì cùng mức P1.
3. US3, US4 (P2), rồi US5, US6 (P3), rồi Polish.
4. Mỗi story xong: chạy test phần app, commit; `make check` trước mỗi commit.
