# Quickstart: Kiểm chứng Phase 5

Chuẩn bị: `make up`; mục Cài đặt có địa chỉ công ty, ngưỡng sát giờ 60, cảnh báo trễ 30; nhân viên `0900000002` có ba đơn Đã liên hệ trong ngày hôm nay, giờ hẹn cách nhau ít nhất 1 giờ; máy ảo Android khởi động lạnh, cài APK mới, đăng nhập `0900000002`. Script giả lập đường đi: `scripts/emulator-route.sh 2000` (đi thẳng về phía bắc 2 km, 50 m mỗi 3 giây, gửi `adb emu geo fix`; đổi điểm đầu bằng `START_LAT`, `START_LNG`).

1. Mục Đơn lên tuyến: đơn 1 có nút Xuất phát nổi bật. Lần đầu bấm, app giải thích lý do ghi vị trí và xin quyền; cho phép.
2. Đơn 1 chuyển "Đang tới", có thông báo thường trực "Đang chạy đơn …"; app hỏi mở Chỉ đường. Bấm Xuất phát ở đơn 2: app không cho.
3. Chạy script giả lập 2 km, chuyển sang Google Maps rồi quay lại: quãng đường vẫn được ghi.
4. Bấm Tới nơi: mở máy ảnh, chụp; màn xác nhận hiện khoảng 2,0 km (1,8–2,2). Sửa thành 2,5, lưu: đơn "Đã tới HH:mm · 2,5 km", thông báo thường trực biến mất.
5. Trang quản lý: lọc Đã tới thấy đơn 1; tuyến của nhân viên hiện giờ xuất phát, giờ tới, "2,5 km (GPS 2,0 km)"; mở ảnh, mở vị trí chụp trên bản đồ. Quản lý sửa km kèm lý do: lịch sử đơn ghi lại.
6. Xuất phát đơn 2 rồi Hủy xuất phát: đơn về Đã liên hệ, lịch sử ghi lần hủy, không còn ghi vị trí.
7. Tắt mạng máy ảo, Xuất phát đơn 2, giả lập 1 km, Tới nơi, chụp ảnh: đơn hiện "Chưa đồng bộ". Bật mạng: trong 1 phút trang quản lý thấy đơn 2 Đã tới với km và ảnh, không trùng lượt.
8. Đặt giờ hẹn đơn 3 thành bây giờ + 32 phút: sau khoảng 2 phút máy hiện nhắc "Còn 30 phút tới giờ hẹn đơn …, chưa xuất phát", kể cả khi app đã tắt; trang quản lý hiện "Sắp trễ"; đổi giờ hẹn thành bây giờ − 5 phút: "Trễ".
9. Xuất phát đơn 3, quản lý chia đơn 3 cho người khác: máy dừng ghi vị trí, báo đơn đã bị lấy lại.
10. Kiểm cơ sở dữ liệu: không có điểm vị trí nào ngoài khoảng các lượt chạy; chạy dọn dữ liệu với ngày giả lập để thấy điểm quá 30 ngày bị xóa.
11. `make check` đạt.
12. Cuối phase: cài APK lên máy Android thật của chủ dự án, chạy một chặng thật ngoài đường, so km với quãng đường trên Google Maps (lệch ≤ 10%).
