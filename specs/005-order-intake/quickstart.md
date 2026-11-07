# Quickstart: Kiểm chứng Phase 2

1. `make up`, `make seed`: có 7 gói và các mẫu.
2. Mở trang quản lý, đăng nhập `0900000001` / `123456`.
3. Bảng giá: thấy 7 gói đúng giá trong spec. Đổi giá Gói 1, đơn cũ không đổi.
4. Nhập Excel: chọn `specs/005-order-intake/don-hang-mau.xlsx`, xem trước 28 dòng, lưu. Nhập lại lần hai: cả 28 dòng bị đánh dấu trùng.
5. Danh sách đơn: lọc "Thủ Đức" và một ngày, số đơn khớp file. Chọn nhiều đơn, thấy tổng giá.
6. Tạo đơn: dán tin nhắn có "2h chiều", giờ ra 14:00. Chọn mẫu, bảng hàng hóa được điền.
7. Đăng nhập app nhân viên `0900000002`: các route mới đều bị từ chối, app vẫn chạy như cũ.
8. `make check` đạt.
