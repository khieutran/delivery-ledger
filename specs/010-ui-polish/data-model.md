# Data Model: Tối ưu cảm giác dùng app nhân viên

Không có dữ liệu mới trên máy chủ hay trên máy (Hive). Chỉ có trạng thái màn hình.

## Trạng thái màn đăng nhập (IntroOverlay + SessionGate)

| Trạng thái | Điều kiện | Hiển thị |
|---|---|---|
| Chưa đăng nhập | phiên `signedOut` | Cảnh mở đầu, nút Bắt đầu, khung nhập khi bấm |
| Đang kiểm tra | form báo `busy = true` | Khung nhập trượt xuống (còn trong cây), vòng tải "Đang vào…" |
| Lỗi | form báo `busy = false` kèm lỗi | Khung nhập trượt lên, giữ số điện thoại, mật khẩu trống, thông báo lỗi |
| Đang tải sẵn | phiên `signedIn`, `prepare` chưa xong, chưa quá 8 giây | Vòng tải "Đang vào…"; màn chính chưa dựng |
| Sẵn sàng | `prepare` xong, lỗi, hoặc quá 8 giây | Dựng màn chính bên dưới, khung hình sau chạy hoạt ảnh ra (xe đi, xé giấy) |
| Phải đổi mật khẩu | phiên `mustChangePassword` | Như hiện nay, không gọi `prepare` |

Chuyển trạng thái: Chưa đăng nhập → Đang kiểm tra → (Lỗi → Đang kiểm tra …) → Đang tải sẵn → Sẵn sàng → màn chính. Mở app khi phiên còn hạn: hoạt ảnh vào chạy song song với Đang tải sẵn; hết hoạt ảnh vào mà chưa Sẵn sàng thì hiện vòng tải.

## Cờ màn Giao Hàng

| Cờ | Bật khi | Tắt khi | Dùng cho |
|---|---|---|---|
| `dragging` (có sẵn) | bắt đầu kéo thẻ | thả thẻ | hoãn tự tải |
| `scrolling` (mới) | `ScrollStartNotification` | `ScrollEndNotification` | hoãn tự tải |
| `seenIds` (mới, trong `AppearOnce`/danh sách) | lần dựng đầu ghi mọi mã đơn | — | thẻ có mã chưa thấy thì chạy hiệu ứng xuất hiện |
