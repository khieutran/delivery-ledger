# Contract: hành vi giao diện và lệnh build

Không có API mới. App dùng lại `POST /auth/login`, `GET /me/orders`, `GET /me/route?day=…` như hiện nay.

## Package dùng chung (`so_giao_hang_core`)

- `SessionGate(prepare: Future<void> Function()?)`: không truyền thì hành vi như cũ (trang quản lý). Có truyền: gọi một lần mỗi khi phiên chuyển sang `signedIn` (đăng nhập hoặc khôi phục phiên), chờ tối đa 8 giây, nuốt lỗi; chỉ dựng `signedIn` khi xong.
- `LoginForm(onBusyChanged: ValueChanged<bool>?)`: báo `true` khi bắt đầu gửi đăng nhập, `false` khi lỗi; khi lỗi xóa ô mật khẩu, giữ số điện thoại, hiện thông báo như hiện nay.
- `IntroOverlay`: khóa `intro-loading` cho vòng tải kèm chữ "Đang vào…"; khung nhập trượt xuống khi bận; hoạt ảnh ra chỉ chạy khi `ready`.

## App nhân viên

- Màn Giao Hàng: không tự tải khi mở nếu dữ liệu vừa tải dưới 30 giây.
- Thẻ chớp: nội dung thẻ không dựng lại theo nhịp chớp; mỗi thẻ trong danh sách nằm trong `RepaintBoundary`.
- Tab Chờ liên hệ: `ListView.builder`, khóa `ValueKey(order.id)`.
- Tự tải lại hoãn khi đang kéo thẻ hoặc đang vuốt; thử lại mỗi giây tới khi rảnh.
- Thẻ có mã đơn mới (không tính lần dựng đầu): mờ dần + giãn 200 ms; giảm chuyển động thì hiện ngay.
- Kéo thẻ (tab Đang giao, Xem tuyến): bắt đầu kéo gọi `HapticFeedback.lightImpact`; thẻ đang kéo phóng to tới 1,03 và đổ bóng elevation 8; giảm chuyển động thì chỉ đổ bóng.
- Android: app xin chế độ màn hình cùng độ phân giải có tần số cao nhất.

## Lệnh build và đo

| Lệnh | Kết quả |
|---|---|
| `make apk HOST=192.168.x.y` | Bản thật trỏ `http://HOST:3000`, chép `~/Downloads/so-giao-hang.apk` |
| `make apk-profile HOST=192.168.x.y` | Bản đo, chép `~/Downloads/so-giao-hang-profile.apk` |
| `make perf HOST=… PHONE=… PASSWORD_FILE=…` | Chạy `integration_test/scroll_perf_test.dart` bằng `flutter drive --profile` trên máy đang nối `adb`, in tóm tắt khung hình |
| Build bản thật với `API_BASE_URL=http://<ngoài mạng nội bộ>` | Gradle dừng, báo "Bản thật chỉ cho phép http tới máy chủ trong mạng nội bộ" |

Cấu hình mạng sinh ra (bản thật, bản đo): `base-config cleartextTrafficPermitted="false"`; nếu `API_BASE_URL` là `http://<địa chỉ nội bộ>` thì thêm `domain-config cleartextTrafficPermitted="true"` cho đúng địa chỉ đó.
