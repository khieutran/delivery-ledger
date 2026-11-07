# Verification: Phase 2 - Gói, bảng giá và nhận đơn

- Test viết trước, thấy đỏ rồi mới code ở từng phần: database, quận/huyện, seed, bảng giá, danh sách đơn, nhập Excel, tạo/sửa/hủy, phân quyền, khung trang quản lý.
- `make check` đạt: backend 209 test, core, admin, mobile, secrets.
- Phân quyền: 13 route mới có trong bảng quyền e2e; nhân viên 403, chưa đăng nhập 401, mật khẩu tạm 403.
- Nhập 500 dòng một lần dưới 1 giây; lọc 500 đơn theo quận và ngày dưới 1 giây (SC-003).

## Chạy thật trên Chrome 1440x900, backend Docker

- Bảng giá có 7 gói đúng giá và 9 mẫu sau `make seed` (`screens/catalog.png`).
- Nhập `don-hang-mau.xlsx`: xem trước 28 dòng, 0 lỗi, "3h chiều" ra 15:00, tiền cọc đọc từ ghi chú, lưu 28 đơn (`screens/import-preview.png`).
- Nhập lại cùng file: 28 dòng bị đánh dấu trùng, không dòng nào được chọn sẵn (`screens/import-duplicates.png`).
- Danh sách: chip quận có số đơn, lọc Thủ Đức ra 5 đơn; lọc Thủ Đức ngày 12/11 ra 1 đơn như trong file; chọn tất cả ra tổng 6.959.000đ (`screens/orders-filter-select.png`).

## Lỗi tìm thấy khi chạy thật

- Bản build web dùng lại cache cũ không có plugin chọn file, bấm Chọn file Excel bị lỗi. Xóa `apps/admin/.dart_tool/flutter_build` rồi build lại là hết. Ghi chú: sau khi thêm plugin cho web phải build sạch.

## Chưa kiểm trên trình duyệt

- Tạo đơn bằng dán tin nhắn và sửa, hủy đơn: đã có test widget và e2e, chưa bấm tay trên Chrome.
- Chờ chủ dự án duyệt giao diện (T036, SC-007).
