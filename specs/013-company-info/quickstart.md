# Quickstart: kiểm chứng Phase 9 (013-company-info)

## 0. Chuẩn bị

- Chạy `make up` để có backend dev.
- Chạy migration, rồi `make seed`. Seed nạp hàng chuẩn giả cho các gói và số điện thoại công ty giả.
- Mở trang quản lý bản release ở cổng 8090.
- Mở máy ảo: khởi động lạnh, cài bản release trỏ `10.0.2.2`, đăng nhập tài khoản nhân viên thử.
- Mật khẩu đọc từ file, không in ra.
- Dữ liệu và ảnh đều là giả. Ảnh mẫu là hình vẽ hoặc ảnh chụp đồ vật giả, không logo.

## 1. Hàng chuẩn của gói (US1)

1. Ở Bảng giá và mẫu, mở Gói 1 và nhập hàng chuẩn: Trái cây 1 mâm, Hoa cúng 1 bình, Nhang đèn 1 bộ.
2. Tạo đơn, chọn Gói 1: bảng hàng tự điền 3 món.
   - Đổi Trái cây thành 2 mâm, thêm Xôi gấc 1 đĩa, xóa Hoa cúng rồi lưu.
   - Mở lại đơn: thấy các nhãn đổi, thêm, bớt.
3. Đổi sang Gói 2 khi bảng hàng đã sửa: trang hỏi lại trước khi thay.
4. Dán tin nhắn có tên gói, rồi nhập một file Excel có tên gói: hàng hóa điền từ gói.
5. Giao đơn cho nhân viên thử. Trên app, chi tiết đơn ghi "Gói 1 · thêm 1, bớt 1, đổi 1"; Trái cây "đổi từ 1"; Hoa cúng gạch ngang có nhãn "bớt".
6. Sửa hàng chuẩn của Gói 1: đơn ở bước 2 không đổi. Ngưng Gói 1: chi tiết đơn vẫn mở được "Hàng chuẩn" với bản lưu cùng đơn.
7. Đơn tạo trước phase này: khung Hàng hóa như cũ, không có nhãn.

## 2. Mẫu bày trí (US2)

1. Trang quản lý:
   - Thêm 3 ảnh JPEG/PNG cho "Cúng xe mới", nhập 5 bước, đổi thứ tự một ảnh.
   - Thử tải ảnh 4 MB thì bị báo quá 3 MB; thử file `.txt` đổi tên thành `.jpg` thì bị báo lỗi.
   - Thử tải ảnh thứ 7 thì bị chặn.
2. App:
   - Chi tiết đơn → Mẫu bày trí: thấy 3 ảnh đúng thứ tự, phóng to được, có 5 bước. Có mạng: ảnh đầu hiện trong 2 giây kể từ lúc chạm (quay màn hình để đếm).
   - Tắt mạng rồi mở lại: vẫn thấy ảnh và bước, có dòng "Chưa có mạng · số liệu lúc …".
3. Ngưng mẫu ở trang quản lý: đơn đang dùng mẫu vẫn mở được mẫu; danh sách Gói và mẫu không còn mẫu đó.

## 3. Thông báo (US3)

1. Trang quản lý → Thông báo: đăng "Từ 20/11 nhận hàng lúc 7:00".
   - Máy ảo nhận thông báo đẩy "Thông báo mới" trong 1 phút (ghi giờ bấm Đăng và giờ thông báo tới).
   - Tab Khác hiện số 1.
2. Bấm thông báo đẩy: mở thẳng thông báo đó, số chưa đọc về 0.
3. Sửa nội dung: app hiện "đã sửa", không có thông báo đẩy mới.
4. Gỡ: kéo để làm mới thì thông báo biến mất.
5. Tắt mạng, mở một thông báo chưa đọc: số giảm ngay. Bật mạng: máy chủ ghi đã đọc, vào lại không hiện chưa đọc.
6. Tạo tài khoản nhân viên mới: thấy các thông báo đang còn, đều chưa đọc.

## 4. Gói và mẫu, Công ty (US4, US5)

1. Tab Khác → Gói và mẫu: đủ gói đang bán đúng thứ tự. Gõ "xe" (không dấu) thì chỉ còn mẫu có chữ "xe".
2. Cài đặt nhập số điện thoại; thử "12345" thì bị báo lỗi.
3. App → Công ty: bấm Gọi mở trình gọi đúng số, bấm Chỉ đường mở Google Maps.

## 5. Cổng chất lượng

- `make check` đạt cả 6 phần.
- Test thu nhập, đơn và thông báo chạy với `TZ=UTC`.
- Màn 320 điểm, chữ 1,5 lần: các màn mới không tràn.
- Mỗi response đổi dạng có test `fromJson` trên JSON đúng như `contracts/api.md`, và đã mở màn thật.
- Ghi kết quả vào `verification.md`, nêu rõ giao diện bị bỏ hoặc đổi: bảng hàng hóa trong hộp sửa mẫu; chọn mẫu không còn điền hàng.
