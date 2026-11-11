# Research: Màn Giao Hàng mới

Chỉ sửa app nhân viên (`apps/mobile`, tính năng `assigned_orders`). Không thêm thư viện, không đổi backend hay trang quản lý.

## R1. Giữ lâu rồi kéo để đổi thứ tự

- **Decision**: `ReorderableListView` của Flutter với `buildDefaultDragHandles: false`, mỗi thẻ chưa tới bọc `ReorderableDelayedDragStartListener` (giữ khoảng 0,5 giây mới nhấc, lướt thì chỉ cuộn). Thẻ đã tới không bọc listener; `onReorder` kẹp vị trí đích không nhỏ hơn số thẻ đã tới. Rung nhẹ bằng `HapticFeedback.selectionClick` khi nhấc. Chạm nhanh vào thẻ mở chi tiết qua `InkWell.onTap`; các nút trong thẻ tự nhận chạm trước.
- **Rationale**: Có sẵn trong Flutter, đã dùng ở Phase 4 (đang dùng tay kéo `ReorderableDragStartListener`); chỉ đổi kiểu bắt đầu kéo.
- **Alternatives**: Tự viết kéo bằng `LongPressDraggable` (nhiều code, tự lo cuộn khi kéo tới mép); giữ tay kéo (chủ dự án muốn bỏ).
- **Thay thế khi không kéo được** (chuẩn trợ năng FR-014 Phase 4): chi tiết đơn có Đưa lên trước, Đưa xuống sau; thẻ khai báo thao tác tùy chỉnh cho trình đọc màn hình (`CustomSemanticsAction`) cùng hai việc đó.

## R2. Nền thẻ chớp vàng, đỏ

- **Decision**: Widget `FlashingCard` dùng `AnimationController` 600 ms `repeat(reverse: true)` nội suy giữa hai màu nền (vàng nhạt `#FFF6D6` ↔ vàng `#FFD54F`; đỏ nhạt `#FFE3E0` ↔ đỏ `#F28B82`). Thẻ cảnh báo dùng chữ màu mực `#10253F`. Dải đầu thẻ nền tối cố định (`#3D2600` chữ vàng, `#B71C1C` chữ trắng). `MediaQuery.disableAnimations` bật thì dừng ở màu giữa (`#FFE58A`, `#F7B4AE`).
- **Rationale**: 600 ms mỗi chiều là 0,83 lần chớp mỗi giây, dưới mức 3 lần mỗi giây của WCAG 2.3.1. Chữ mực đạt tương phản trên cả hai đầu màu (thấp nhất khoảng 6,5:1 trên `#F28B82`), kiểm bằng test như `app_theme_test` hiện có.
- **Alternatives**: Đổi độ mờ một lớp phủ (màu trên thẻ xanh bị đục, đã thấy ở bản mẫu); chỉ viền (chủ dự án chọn nền).

## R3. Đồng hồ phút cho Gần trễ, Trễ

- **Decision**: Hàm thuần `lateLevel(order, now, lateMinutes)` trả `none | soon(minutesLeft) | late(minutesLate)` (Còn N phút làm tròn lên; Trễ N phút làm tròn xuống, tối thiểu 1). Màn có `MinuteTicker` (`Timer` hẹn tới đầu phút kế tiếp rồi lặp mỗi phút, nhận hàm `now` để test) gọi dựng lại thẻ. Giờ hẹn tính theo giờ Việt Nam như `appointmentOf` của Phase 5; ngưỡng là `lateMinutes` trả kèm tuyến.
- **Rationale**: Không cần giây; một lần dựng lại mỗi phút rất nhẹ. Logic thuần dễ test các mốc biên.
- **Alternatives**: Lấy `late` từ máy chủ (chỉ đúng tại lúc tải, không tự chuyển khi màn đang mở).

## R4. Kéo xuống để làm mới

- **Decision**: `RefreshIndicator` bao danh sách của cả hai tab, `physics: AlwaysScrollableScrollPhysics()` để kéo được cả khi danh sách trống. Kéo thì tải lại đơn, tuyến hôm nay và tuyến các ngày tới. Bỏ `IconButton` làm mới.
- **Rationale**: Thao tác chuẩn của Android, có sẵn.

## R5. Tự tải lại, biết có mạng trở lại mà không thêm thư viện

- **Decision**: Bộ hẹn giờ trong màn Giao Hàng: lần tải gần nhất thành công thì hẹn 2 phút; lần tải gần nhất lỗi mạng (đang xem bản lưu) thì thử lại mỗi 10 giây. Dừng khi app ở nền (`AppLifecycleListener`), tải ngay khi app trở lại. Hàng chờ của Phase 3 và Phase 5 gửi bù sau mỗi lần tải thành công như hiện nay.
- **Rationale**: Đạt SC-005 (≤ 10 giây) mà không thêm `connectivity_plus`; chỉ thử mỗi 10 giây khi đang mở màn và đang mất mạng nên ít tốn pin. Đúng nguyên tắc VIII.
- **Alternatives**: `connectivity_plus` (thêm thư viện, vẫn phải thử gọi máy chủ vì có Wi-Fi chưa chắc tới được máy chủ); Redis ở máy chủ (không giúp khi máy mất mạng).

## R6. Đổi thứ tự trong ngày giao

- **Decision**: Thả thẻ thì lưu thứ tự mong muốn của ngày đó vào Hive và gửi `POST /me/route/confirm` với đủ đơn của tuyến (đã tới đứng đầu). Mất mạng thì giữ thứ tự trên máy, thẻ vẫn đúng thứ tự mới, gửi lại ở lần tải thành công kế tiếp. Máy chủ trả `ROUTE_STALE` (tuyến đổi trong lúc đó) thì tải lại tuyến, áp thứ tự tương đối của bản trên máy cho các đơn còn lại, đơn mới nối cuối, rồi gửi lại một lần.
- **Rationale**: Dùng lại API chốt của Phase 4, không cần route mới. Chốt lại tuyến hôm nay cũng ghi giờ chốt mới, trang quản lý thấy thứ tự mới ngay (đánh đổi đã chấp nhận: giờ chốt trên web là lần đổi thứ tự gần nhất). Đơn đã tới luôn đứng đầu danh sách gửi, theo giờ tới.
- **Alternatives**: Thêm route riêng chỉ đổi thứ tự (đổi backend không cần thiết); chỉ đổi trên máy (quản lý và Cả tuyến trên máy khác thấy thứ tự cũ).

## R7. Ô Tuyến ngày mai và các ngày sau

- **Decision**: App tính các ngày tới từ danh sách đơn đang giữ (`GET /me/orders`): đơn Đã liên hệ có ngày hẹn sau hôm nay, gom theo ngày. Mỗi lần tải, app tải tuyến (`GET /me/route?day=`) cho từng ngày đó để có trạng thái chốt và lý do; lưu bản sao như Phase 4. Ô ngày mai và các dòng ngày sau đọc từ đó.
- **Rationale**: Số ngày tới có đơn thường ít (≤ 7); không cần trường tóm tắt mới ở backend.
- **Alternatives**: Endpoint tóm tắt nhiều ngày (thêm code backend, test, bảng quyền cho một nhu cầu nhỏ).

## R8. Đơn đang chạy từ hôm trước

- **Decision**: `GET /me/orders` chỉ trả đơn từ hôm nay, nên khi lượt đang mở trên máy thuộc một đơn không có trong danh sách, app tải riêng đơn đó (`GET /me/orders/:id` có sẵn). Đơn đó có ngày hẹn trước hôm nay thì tab Đang giao đặt trên cùng, không số, ghi ngày hẹn. Không đưa vào lệnh đổi thứ tự của hôm nay. (Điều chỉnh khi làm T010: bản đầu định ghép từ danh sách đơn, nhưng danh sách không có ngày đã qua.)
- **Rationale**: Không để lượt chạy bị "mất" khi qua ngày; nhân viên vẫn Tới nơi hoặc Hủy xuất phát được.

## R9. Màn Xem tuyến

- **Decision**: Đổi `RouteView` hiện có thành màn Xem tuyến cho một ngày tới: thẻ theo khuôn mới (không nút chính), giữ dòng chặng có cảnh báo Sát giờ, Sai thứ tự giờ và nút từ chối từ cảnh báo, giữ khung trạng thái và nút Chốt tuyến ở cuối. Bỏ nút Lên, Xuống, tay kéo.
- **Rationale**: Giữ nguyên logic chốt và cảnh báo đã test ở Phase 4, chỉ thay phần thẻ và cách kéo.
