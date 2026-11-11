# Research: Tối ưu cảm giác dùng app nhân viên

Ngày: 2026-11-11. Đọc code hiện tại trên nhánh `010-ui-polish` (tách từ `009-courier-home`).

## Hiện trạng đo được trước khi nghiên cứu

- Bản cài trên máy chủ dự án là bản gỡ lỗi (`app-debug.apk`, 148 MB). Bản gỡ lỗi chạy mã chưa biên dịch trước và bật kiểm tra, chậm hơn bản thật nhiều lần: đây là nguyên nhân lớn nhất của cả hai lỗi "đơ" và "giật".
- Bản thật build thử (`app-release.apk`, 54,5 MB) **không kết nối được** máy chủ `http://192.168.31.249:3000` vì chỉ `src/debug/AndroidManifest.xml` cho phép `usesCleartextTraffic`; bản thật và bản profile chặn mọi `http://`.
- Đăng nhập: `IntroOverlay` (packages/core) chạy hoạt ảnh ra (xe chạy đi 800 ms rồi xé giấy 900 ms) ngay khi phiên chuyển sang đã đăng nhập; cùng lúc `SessionGate` dựng màn chính bên dưới và màn chính mới bắt đầu tải đơn ở khung hình sau. Vì vậy hoạt ảnh xé giấy phải chạy cùng lúc dựng màn, đọc Hive và tải mạng (khựng), rồi lộ ra màn trống trước khi đơn bật ra.
- `FlashingCard` dựng lại **cả** `DeliveryCard` (chữ, nút, bố cục) mỗi khung hình (60 lần mỗi giây) chỉ để đổi màu nền; các thẻ không có lớp vẽ riêng nên thẻ bên cạnh cũng bị vẽ lại.
- Tab Chờ liên hệ dựng mọi thẻ cùng lúc (`ListView(children: …)`); tab Đang giao và Xem tuyến đã dựng dần (`ReorderableListView.builder`).
- `AutoRefresh` đã hoãn khi `busy()` (đang kéo thẻ) và thử lại mỗi giây; chưa biết khi nào đang vuốt.
- Kéo thẻ dùng `ReorderableDelayedDragStartListener` mặc định: không rung, thẻ được kéo không nổi lên.

## R1. Tải sẵn đơn trước khi vào màn chính

**Decision**:
1. `SessionGate` nhận thêm tham số tùy chọn `prepare: Future<void> Function()?`. Trang quản lý không truyền nên không đổi gì (trang quản lý dùng `signedOut` riêng, không có `IntroOverlay`).
2. `SessionGate` chỉ dựng `signedIn` sau khi `prepare` xong (hoặc quá 8 giây, hoặc lỗi; lỗi bị nuốt vì màn chính tự báo lỗi tải như hiện nay). Trong lúc chờ, `IntroOverlay` vẫn phủ lên.
3. `IntroOverlay` nhận `ready: bool` từ `SessionGate`. Khi đã đăng nhập mà chưa `ready`: ẩn khung nhập, hiện vòng tròn tải và chữ "Đang vào…" trên cảnh mở đầu. Khi `ready`: đợi một khung hình (để màn chính dựng xong bên dưới) rồi mới chạy hoạt ảnh ra hiện có.
4. App nhân viên truyền `prepare: () => orders.refresh()` (tải đơn và tuyến hôm nay). Khi mở app mà phiên còn hạn, `prepare` chạy song song với hoạt ảnh vào 1,5 giây nên thường không thấy vòng tải.
5. `AssignedOrdersScreen` không tải lại lần nữa khi mở nếu dữ liệu vừa tải dưới 30 giây (tránh gọi mạng hai lần ngay sau đăng nhập).

**Rationale**: Màn chính dựng một lần với dữ liệu đầy đủ, xảy ra lúc đang hiện vòng tải (một lần khựng nhỏ không thấy rõ) thay vì giữa hoạt ảnh xé giấy. Giữ nguyên `SessionController` và luồng đổi mật khẩu (trạng thái `mustChangePassword` không gọi `prepare`).

**Alternatives considered**:
- Đổi hoạt ảnh ra thành mờ dần 300 ms như spec nháp: bỏ hoạt ảnh xe và xé giấy đã duyệt ở Phase 3. Không làm vì nguyên tắc báo rõ giao diện bị bỏ; hoạt ảnh hiện có không phải nguyên nhân giật, nguyên nhân là việc nặng chạy cùng lúc. Spec sửa FR-003 theo hướng này, chủ dự án quyết lại nếu vẫn muốn mờ dần.
- Tải đơn trong `SessionController.login`: trộn nghiệp vụ đơn vào package dùng chung. Loại.

## R2. Đóng khung nhập ngay khi bấm Đăng nhập

**Decision**: `LoginForm` nhận callback tùy chọn `onBusyChanged(bool)`. `IntroOverlay` nghe callback: `true` thì trượt khung nhập xuống (giữ widget trong cây để còn số điện thoại) và hiện vòng tải; lỗi thì `false` và khung trượt lên lại kèm thông báo lỗi, mật khẩu bị xóa. Trang quản lý không truyền callback nên giữ nút có vòng tải như hiện nay.

**Rationale**: Đúng ý chủ dự án (bấm OK là khung đóng), giữ trạng thái form mà không phải đưa số điện thoại ra ngoài.

**Alternatives considered**: Giữ khung nhập tới khi kiểm tra mật khẩu xong rồi mới đóng: ít thay đổi hơn nhưng không đúng yêu cầu.

## R3. Thẻ chớp chỉ vẽ lại nền

**Decision**: Tách `DeliveryCard` thành phần nội dung (không đổi theo nhịp chớp) và phần nền. `FlashingCard` nhận `child` dựng sẵn và chỉ đổi lớp nền: `AnimatedBuilder(animation, child: RepaintBoundary(child: nội dung), builder: (_, child) => DecoratedBox(màu, child))`. Mỗi thẻ trong danh sách bọc `RepaintBoundary` để nhịp chớp không vẽ lại thẻ khác. Kiểm tra bằng test đếm số lần dựng nội dung (không tăng theo nhịp chớp).

**Rationale**: Mỗi nhịp chỉ còn tô một hình chữ nhật bo góc; nội dung được vẽ một lần rồi dùng lại.

**Alternatives considered**: `ColorTween` qua `TweenAnimationBuilder` (vẫn dựng lại cả cây con); `CustomPainter` vẽ nền (tương đương nhưng nhiều code hơn).

## R4. Vuốt: dựng dần, hoãn tự tải, giữ vị trí, hiệu ứng thẻ mới

**Decision**:
- Tab Chờ liên hệ chuyển sang `ListView.builder` với `ValueKey(order.id)` cho mỗi thẻ.
- `NotificationListener<ScrollNotification>` ở hai tab đặt cờ đang vuốt (bắt đầu ở `ScrollStartNotification`, hết ở `ScrollEndNotification`); `AutoRefresh.busy` thành "đang kéo thẻ **hoặc** đang vuốt". `AutoRefresh` đã tự thử lại mỗi giây khi bận nên không cần sửa lớp này.
- Giữ vị trí: danh sách giữ `ScrollController` qua các lần tải và thẻ có khóa theo mã đơn, nên Flutter giữ đúng thẻ; test kiểm vị trí cuộn không đổi sau khi tải lại có thêm đơn ở cuối.
- Thẻ **mới xuất hiện** (mã đơn chưa có ở lần dựng trước, không tính lần dựng đầu) hiện bằng mờ dần và giãn chiều cao 200 ms (widget nhỏ `AppearOnce`). Thẻ **bị bỏ** biến mất ngay: `ReorderableListView` không hỗ trợ hiệu ứng rời danh sách, còn tự giữ "bóng" thẻ cũ thì phức tạp và dễ lệch thứ tự kéo. Spec sửa FR-009 theo hướng này.
- Giảm chuyển động: `AppearOnce` hiện ngay.

**Alternatives considered**: `AnimatedList`/`SliverAnimatedList` (không dùng chung được với kéo đổi thứ tự); thư viện `implicitly_animated_reorderable_list` (đã ngừng phát triển).

## R5. Kéo thẻ: nổi lên và rung

**Decision**: Cả `today_view.dart` và `route_view.dart` dùng chung một hàm `liftedCardDecorator` truyền vào `proxyDecorator` của `ReorderableListView`: theo animation của Flutter, phóng to 1,00 → 1,03 và `Material` đổ bóng (elevation 0 → 8), giữ màu thẻ. `onReorderStart` gọi `HapticFeedback.lightImpact()`. Giảm chuyển động: chỉ có bóng, không phóng to. Thả tay dùng hoạt ảnh hạ xuống có sẵn của `ReorderableListView` (khoảng 250 ms).

**Rationale**: Có sẵn trong Flutter, không thêm thư viện. Thẻ đã giao không có `ReorderableDelayedDragStartListener` nên không rung, không nổi.

## R6. Màn 90/120 Hz trên Android

**Decision**: Tự viết khoảng 15 dòng Kotlin trong `MainActivity.onCreate`: chọn trong `display.supportedModes` chế độ cùng độ phân giải với chế độ hiện tại có tần số cao nhất, gán `window.attributes.preferredDisplayModeId`. Chạy từ Android 6 (API 23) trở lên; hệ thống từ chối (tiết kiệm pin) thì Android tự giữ 60 Hz, không có lỗi.

**Rationale**: Không thêm thư viện cho việc 15 dòng (nguyên tắc VIII). Flutter tự theo tần số màn hình khi hệ thống cho phép.

**Alternatives considered**: Plugin `flutter_displaymode` (làm đúng việc này, thêm phụ thuộc và kênh nền không cần thiết).

## R7. Bản cài thật kết nối máy chủ trong mạng nhà

**Decision**:
- Thêm `android/app/src/main/res/xml/network_security_config.xml` được **sinh lúc build** bởi Gradle: đọc `API_BASE_URL` từ `dart-defines` mà Flutter truyền vào Gradle. Nếu là `http://` và máy chủ là địa chỉ nội bộ (192.168.0.0/16, 10.0.0.0/8, 172.16.0.0/12, `localhost`, `127.0.0.1`, `10.0.2.2`) thì cho phép không mã hóa **chỉ với đúng máy chủ đó**; ngược lại mọi kết nối phải mã hóa. Nếu là `http://` tới địa chỉ ngoài mạng nội bộ thì bản build thật **dừng với lỗi** để không bao giờ phát hành bản dùng `http` ra ngoài.
- File cấu hình sinh vào thư mục build (không nằm trong git); manifest chính trỏ tới `@xml/network_security_config`.
- Bản gỡ lỗi giữ `usesCleartextTraffic` như hiện nay.
- `Makefile` thêm `make apk HOST=<ip>` (bản thật) và `make apk-profile HOST=<ip>` (bản đo): build với `API_BASE_URL=http://<ip>:3000`, chép vào `~/Downloads/so-giao-hang.apk` (bản đo: `so-giao-hang-profile.apk`). Ký bằng khóa gỡ lỗi như hiện nay nên cài đè được.

**Rationale**: Network security config của Android chỉ nhận tên máy hoặc IP cụ thể, không nhận dải địa chỉ; sinh theo đúng máy chủ đang dùng còn chặt hơn cho phép cả dải. Spec sửa FR-012 theo hướng này.

**Alternatives considered**: Bật `usesCleartextTraffic` cho bản thật (mở `http` cho mọi địa chỉ, sai nguyên tắc bảo mật); ghi cứng IP nhà vào repo (lộ thông tin mạng, phải sửa mỗi lần IP đổi).

## R8. Đo độ mượt trên máy thật

**Decision**:
- Thêm `integration_test` (gói đi kèm Flutter SDK, không tải từ ngoài) vào `dev_dependencies`.
- Test đo `apps/mobile/integration_test/scroll_perf_test.dart`: đăng nhập bằng tài khoản thử (số điện thoại, mật khẩu truyền qua `--dart-define` lúc chạy, không ghi vào code), vuốt mỗi tab 10 giây bằng `tester.fling` lặp lại trong `binding.watchPerformance`, xuất tóm tắt thời gian dựng và vẽ từng khung (`FrameTimingSummarizer`): số khung trễ, khung chậm nhất, trung bình 90/99%.
- Chạy bằng `flutter drive --profile` trên điện thoại kết nối `adb` (USB hoặc gỡ lỗi không dây); kết quả ghi vào `verification.md` trước và sau khi sửa.
- Dữ liệu: script `scripts/seed-perf-orders.sh` tạo 20 đơn hôm nay cho tài khoản thử (5 đơn có giờ hẹn quanh giờ chạy để chớp) và 20 đơn chờ liên hệ, bằng API quản lý sẵn có; dữ liệu giả.
- Test đo không chạy trong `make check` (cần máy thật); CI không đổi.

**Rationale**: Có số liệu lặp lại được để so trước và sau, đúng FR-014; không phụ thuộc cảm nhận.

**Alternatives considered**: Bật "Hiển thị cột GPU" trong tùy chọn nhà phát triển và nhìn bằng mắt (không ra số); DevTools ghi tay (khó lặp lại).

## R9. Kiểm soát chất lượng tự động

**Decision**: Test widget cho: màn chờ đăng nhập (đóng khung, vòng tải, lỗi mở lại, `prepare` quá 8 giây vẫn vào, không truyền `prepare` thì như cũ), `FlashingCard` không dựng lại nội dung, cờ đang vuốt hoãn tự tải, thẻ mới có hiệu ứng còn lần dựng đầu thì không, kéo thẻ có rung (kênh `HapticFeedback` giả) và proxy có bóng; test Gradle không viết (kiểm bằng build thật trong quickstart). Toàn bộ test cũ phải đạt.
