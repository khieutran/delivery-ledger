# Quickstart: kiểm chứng tối ưu cảm giác dùng app

## Chuẩn bị

- `make up` (backend chạy trong Docker), lấy IP của Mac: `ipconfig getifaddr en0`.
- Điện thoại Android cùng wifi với Mac, bật gỡ lỗi USB hoặc gỡ lỗi không dây; `adb devices` thấy máy.
- Tài khoản thử nhân viên (dữ liệu giả); mật khẩu để trong file trên máy, không dán vào lệnh.
- `scripts/seed-perf-orders.sh <số điện thoại>`: tạo 20 đơn hôm nay (5 đơn giờ hẹn quanh lúc chạy để chớp) và 20 đơn chờ liên hệ.

## 0. Đo trước khi sửa (FR-014)

Trên commit trước phần sửa vuốt (sau khi có R7 và R8):

```bash
make perf HOST=<ip> PHONE=<số> PASSWORD_FILE=<file>
```

Ghi vào `verification.md`: số khung trễ, khung dựng và vẽ chậm nhất, trung bình 90/99% cho mỗi tab.

## 1. Bản cài thật (US5)

1. `make apk HOST=<ip>` → có `~/Downloads/so-giao-hang.apk` dưới 74 MB; cài đè lên bản đang dùng không phải gỡ.
2. Đăng nhập được, thấy đơn.
3. `API_BASE_URL=http://example.com:3000` build bản thật → build dừng với lỗi đã nêu ở contracts.
4. Mở `build/…/network_security_config.xml` đã sinh: chỉ có đúng IP của Mac.

## 2. Đăng nhập liền mạch (US1)

1. Đăng xuất, bấm Bắt đầu, nhập đúng → bấm Đăng nhập: khung trượt xuống ngay, vòng tải "Đang vào…", sau đó xe chạy đi, giấy xé lộ màn chính đã có đủ thẻ; không thấy màn trống.
2. Nhập sai mật khẩu: khung trượt lên lại, còn số điện thoại, mật khẩu trống, báo lỗi.
3. Tắt wifi Mac (máy chủ không tới được) rồi đăng nhập bằng phiên cũ còn bản lưu: quá 8 giây vẫn vào màn chính với dòng "Đang xem dữ liệu lúc …".
4. Bật giảm chuyển động (xóa hiệu ứng động): vào thẳng màn chính khi tải xong.
5. Trang quản lý web: đăng nhập như cũ.

## 3. Vuốt mượt (US2) và tần số cao (US4)

1. `make perf …` sau khi sửa: 0 khung trễ ở mỗi tab (60 Hz); ghi số liệu cạnh số đo trước.
2. Máy 90/120 Hz: bật "Hiện tốc độ làm mới" trong tùy chọn nhà phát triển, vuốt danh sách thấy 90/120.
3. Đang vuốt thì chờ qua mốc tự tải 2 phút: danh sách không giật lại giữa lúc vuốt; ngừng vuốt thì tải.
4. Thêm một đơn mới cho tài khoản từ trang quản lý rồi kéo xuống làm mới: thẻ mới hiện dần, vị trí đang xem giữ nguyên.

## 4. Kéo thẻ (US3)

1. Giữ lâu thẻ chưa giao ở tab Đang giao: máy rung nhẹ, thẻ nổi lên có bóng; kéo lên rồi thả: thẻ hạ xuống, thứ tự lưu như feature 009.
2. Làm tương tự ở màn Xem tuyến ngày mai.
3. Giữ lâu thẻ đã giao: không rung, không nổi.

## 5. Cổng chất lượng

`make check` đạt cả 6 phần; SC-005: chủ dự án tự thử trên máy và xác nhận.
