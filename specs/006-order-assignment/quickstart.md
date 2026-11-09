# Quickstart: Kiểm chứng Phase 3

Chuẩn bị: `backend/secrets/firebase-service-account.json` và `apps/mobile/android/app/google-services.json` có trên máy (không có trong git). `make up`, `make seed`, có đơn mẫu từ `specs/005-order-intake/don-hang-mau.xlsx`.

1. Trang quản lý, đăng nhập `0900000001` / `123456`. Lọc Thủ Đức, chọn hết, bấm Chia cho nhân viên: hộp chọn chỉ có nhân viên đang hoạt động kèm số đơn. Chọn `0900000002`. Các đơn hiện tên người nhận, trạng thái Đã chia.
2. Máy ảo Android chạy app nhân viên, đăng nhập `0900000002` rồi để app chạy nền. Lặp lại bước 1 với một quận khác: trong 10 giây máy ảo hiện một thông báo "Có N đơn mới". Bấm vào: mở đúng ngày.
3. App: chỉ thấy đơn đã chia cho mình. Mở một đơn: đủ khách, số điện thoại, địa chỉ, ngày âm, hàng hóa, cọc, ghi chú; không có giá bán.
4. Bấm Gọi khách, quay lại app, ghi Chưa gọi được kèm ghi chú: trang quản lý hiện "Chưa gọi được 1". Ghi Đã gọi được: đơn sang Đã liên hệ ở cả hai bên.
5. Tắt mạng máy ảo, ghi liên hệ cho một đơn khác: app hiện "Chưa đồng bộ". Bật mạng: bản ghi lên máy chủ đúng một lần.
6. Trang quản lý: chia lại một đơn sang nhân viên khác, hủy một đơn, đổi giờ một đơn. Máy ảo nhận ba thông báo tương ứng; đơn chuyển và đơn hủy biến khỏi app.
7. Mở chi tiết đơn trên trang quản lý: thấy lịch sử chia, chia lại, các lần liên hệ.
8. Đăng xuất app: chia thêm đơn, máy ảo không nhận thông báo; bảng `notifications` ghi kết quả không có thiết bị.
9a. App nhân viên, mục Chờ liên hệ: bấm Từ chối một đơn, gõ lý do "Trùng giờ đơn khác". Đơn biến khỏi app; trang quản lý thấy dấu "Bị trả về" kèm lý do, lọc "Bị trả về" ra đúng đơn đó; chia lại cho nhân viên khác thì dấu mất.
9. Đổi `PUSH_DRIVER=fake`, chia một đơn: không có thông báo trên máy, bảng `notifications` có dòng `FAKE`.
10. `make check` đạt, gồm bảng quyền mới.
