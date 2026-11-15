# Quickstart: kiểm chứng Phase 8 (014-work-schedule)

## 0. Chuẩn bị

- `make up` (áp migration 014), `make seed` (lịch giả tuần này và tuần sau cho nhân viên giả, chừa một người chưa đăng ký).
- Trang quản lý bản release; app nhân viên bản release trên máy ảo (`10.0.2.2`), tài khoản bot `0900000021`.
- Seed chỉ tạo lịch cho nhân viên giả. Tài khoản thử khác (ví dụ số điện thoại anh dùng trên máy thật) chưa có lịch nên chưa chia đơn được: dùng "Điền nhanh: đủ 2 ca cả tuần" ở mục Lịch làm việc.
- Test ngày giờ chạy với `TZ=UTC`.

## 1. Nhân viên đăng ký (US1)

1. Tab Khác → Lịch làm việc: mở Tuần sau, 7 ngày, mỗi ngày hai ô Ca sáng, Ca chiều.
2. Chọn vài ca, ghi chú một ngày, Gửi: báo "Đã gửi lịch"; trang quản lý thấy ngay.
3. Ngày đã qua 12:00 hôm trước hiện "Đã khóa"; bấm ô thì báo. Máy chủ trả `DAY_LOCKED` nếu gửi thẳng (e2e).
4. Mở màn lịch trên máy ảo, quản lý sửa một ngày của bot, rồi bot đổi một ngày khác và Gửi: app báo "Quản lý vừa sửa lịch, xem lại rồi gửi", tải bản mới có chỗ quản lý sửa.
5. Ca đang có đơn có chấm vàng, không bỏ được.
6. Tắt mạng, khởi động lạnh: thấy bản lưu kèm giờ; Gửi báo cần có mạng.

## 2. Quản lý xem và sửa (US2)

1. Mục Lịch làm việc: hàng 7 ngày có số người mỗi ca; góc phải tên người chưa đăng ký.
2. Bấm một ngày: tên người ca sáng, ca chiều, người nghỉ, người chưa đăng ký.
3. Sửa ca của bot ở ngày đã khóa với nhân viên: lưu được, máy ảo nhận thông báo, bấm vào mở đúng tuần.
4. Bỏ ca đang có đơn: báo lỗi kèm mã đơn.
5. "Điền nhanh" cho người chưa đăng ký: đủ 2 ca cả tuần.

## 3. Chia đơn theo lịch (US3)

1. Chọn đơn sáng và chiều một ngày, mở Chia đơn: người đủ lịch "Có lịch" đứng đầu; người thiếu ca, chưa đăng ký bị làm mờ kèm lý do.
2. Gửi thẳng `POST /orders/assign` cho người thiếu lịch: 409 `SCHEDULE_CONFLICT`, không đơn nào bị chia.
3. Đổi giờ đơn đã chia sang ca người giữ không đăng ký: form báo lỗi, đơn không đổi.

## 4. Nhắc (US4)

- e2e đặt giờ giả 08:00 Chủ nhật: chỉ người chưa gửi lịch tuần sau nhận một nhắc; chạy lại không gửi thêm.
- Trên máy thật chỉ kiểm thông báo đổi lịch (mục 2.3); nhắc 08:00 Chủ nhật kiểm bằng e2e với `now` giả, không đổi đồng hồ máy.

## 5. Cổng chất lượng

- `make check` đạt 6 phần; test ngày giờ chạy với `TZ=UTC`.
- Màn 320 điểm, chữ 1,5 lần (app) và 1280×800 (trang quản lý) không tràn.
- Response đổi dạng có test `fromJson` trên JSON đúng `contracts/api.md` và đã mở màn thật.
- Ghi `verification.md`, nêu rõ giao diện thêm mới hoặc đổi (hộp chia đơn có nhãn lịch, người không có lịch bị làm mờ).
