# Quickstart: kiểm chứng Phase 6

## Chuẩn bị

- `make up`; máy ảo `Pixel_6` khởi động lạnh; `make apk HOST=10.0.2.2` rồi cài.
- Trang quản lý chạy local (README). Cài đặt → Tài khoản nhận tiền: ngân hàng bất kỳ trong danh sách, số tài khoản và tên giả.
- Tài khoản nhân viên thử (dữ liệu giả) có 3 đơn hôm nay đã chốt tuyến: A (giá 1.500.000đ, cọc 500.000đ), B (giá 900.000đ, cọc 0), C (giá 800.000đ, cọc 800.000đ).

## 1. Hoàn thành đơn (US1)

1. Đơn A: Xuất phát, Tới nơi (Phase 5). Thẻ có nút Ảnh báo cáo.
2. Chụp Ảnh trước; thoát app, mở lại: ảnh còn; chụp Ảnh sau; nút Tiếp tắt, ghi "Còn thiếu: Ảnh toàn cảnh". Chụp nốt → Tiếp.
3. Thanh toán: Còn phải thu 1.000.000đ; Tiền mặt điền sẵn 1.000.000đ → Xác nhận. Thẻ "Hoàn thành HH:mm · công …".
4. Đơn B: chọn Chuyển khoản → mã VietQR quét bằng app ngân hàng thật (không chuyển) thấy đúng tài khoản, 900.000đ, nội dung mã đơn; chụp ảnh chuyển khoản → Xác nhận.
5. Đơn C: chỉ có Không thu thêm.
6. Tắt mạng máy ảo, hoàn thành một đơn: thẻ "Chưa đồng bộ"; bật mạng: máy chủ có đúng 1 bản, đủ ảnh trong 30 giây.

## 2. Công (US2)

1. Thứ tự tuyến A(1), B(2), C(3); hoàn thành B trước A: sau khi A hoàn thành, A công 120.000đ + phí km, B và C 100.000đ + phí km.
2. Sửa km của B thành 18,4 km trước khi chốt ca: phí km B = 17.000đ.
3. Quản lý thêm bảng giá đơn sau 110.000đ hiệu lực ngày mai: công A, B, C không đổi.

## 3. Chốt ca (US3)

1. Khi còn đơn trên tab Đang giao: nút Chốt ca tắt kèm lý do.
2. Hết đơn: Chốt ca → tiền mặt 1.000.000đ, công tổng, phải nộp = tiền mặt − công.
3. Quản lý chia thêm đơn D hôm nay: tab Đang giao có D; giao xong chốt ca thứ hai chỉ gồm D.

## 4. Đối soát (US4) và Cài đặt (US5)

1. Trang quản lý → Đối soát: lọc nhân viên thử, tick A, B, C; thanh tổng khớp số của ca; tạo phiếu với thực nhận = phải nộp → ba đơn "Đã đối soát · phiếu 1"; ca của nhân viên "Đã đối soát".
2. Tick lại A: không được (đã có phiếu).
3. Chi tiết đơn A: ba ảnh có nhãn, tiền mặt, công, ca, phiếu.
4. Nhân viên không mở được Cài đặt, Đối soát (API trả 403).

## 5. Cổng chất lượng

`make check` đạt 6 phần; test biên tiền đạt (FR-015); không có chữ "tip" trong app (`grep -ri tip apps/*/lib` không ra màn hình nào).
