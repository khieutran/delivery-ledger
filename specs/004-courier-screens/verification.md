# Verification: Làm mới các màn app nhân viên

- RED rồi GREEN cho từng phần: danh sách, chi tiết, thêm đơn, thu nhập, tab Khác, test tràn ở 320 và 390 điểm với chữ 1,5 lần.
- `make check` đạt: mobile, admin, core, backend 138, secrets.
- Android `Pixel_6`, đăng nhập `0900000002`: thêm đơn nhập tay, bắt đầu ca, mở chi tiết, sửa đơn, nhập km và tip, hoàn thành, xem đơn đã giao chỉ đọc, thu nhập tháng 195.000đ khớp chi tiết, tab Khác. Ảnh trong `screens/`.

## Lỗi tìm thấy khi chạy thật

- `OrderRepository.updateOrder`, `updateStatus`, `updateDeposit` dựng lại đơn và bỏ mất tên khách, số điện thoại, tin nhắn gốc. Bắt đầu ca hoặc hoàn thành đơn là đơn nhập tay thành "Khách hàng". Đã có test tái hiện trong `apps/mobile/test/data/delivery_flow_test.dart` và sửa bằng `copyWith`. Đơn đã hỏng trên máy ảo trước khi sửa không tự phục hồi.

## Chưa kiểm

- Dán tin nhắn trên máy thật, vì `adb` không gõ được xuống dòng. Đã có test widget cho luồng này.
- Màn kiểm tra kết nối, hồ sơ, đổi mật khẩu trên máy thật. Đã có test widget.
- Nhãn đọc màn hình của lịch đang là tiếng Anh do thư viện lịch.
- Chờ chủ dự án duyệt giao diện (T026, SC-006).
