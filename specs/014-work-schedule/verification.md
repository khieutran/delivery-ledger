# Verification: Lịch làm việc theo tuần (Phase 8)

## T001 - Trước khi sửa code (2026-11-15)

Nhánh `014-work-schedule` tách từ `013-company-info` tại `ac36832` (Phase 9 hoàn tất, chưa merge vào `main`). Từ đó tới khi bắt đầu code chỉ thêm tài liệu trong `specs/014-work-schedule/`, không đổi code. `make check` đã đạt 6 phần ở chính `ac36832` (secrets, pub, mobile, admin, core, backend; backend 551 test).

## T012 - App nhân viên trên máy ảo (2026-11-15, 10:25 Chủ nhật)

APK release `API_BASE_URL=http://10.0.2.2:3000`, máy ảo Pixel_6 khởi động lạnh, tài khoản bot Nhân Viên Máy Thử (lịch tuần sau xóa trước trên dữ liệu dev để đăng ký từ đầu).

| Bước quickstart mục 1 | Kết quả |
|---|---|
| 1. Khác → Lịch làm việc | Đạt. Chủ nhật nên mở thẳng Tuần sau 16/11–22/11, mỗi ngày Ca sáng, Ca chiều, ghi chú, hạn "Đổi được tới 12:00 hôm trước". |
| 2. Chọn và gửi | Đạt. Chọn cả tuần, bỏ chiều 17/11, Gửi: "Đã gửi lịch, có hiệu lực ngay", "Đã gửi lúc 10:26 · 13 ca"; trang quản lý thấy ngay. SC-001: 31 giây từ lúc bấm mục tới lúc gửi xong, kể cả thời gian công cụ chụp và đọc màn hình (dưới 1 phút). |
| 3. Ngày đã khóa | Đạt. Tuần này: mỗi ngày "Đã khóa · muốn đổi, báo quản lý", bấm ô báo "Ngày này đã khóa. Muốn đổi, báo quản lý.", nút "Tuần này đã khóa" bị tắt. |
| 4. Quản lý sửa trong lúc app đang mở | Đạt. Quản lý bỏ chiều thứ Sáu 20/11 qua API; app bỏ chiều 16/11 rồi Gửi lại: "Quản lý vừa sửa lịch, xem lại rồi gửi", tải bản mới 12 ca có chỗ quản lý sửa, thay đổi trên máy chưa gửi bị bỏ. |
| 5. Chấm vàng ca có đơn | Bot chưa có đơn tuần sau; phần này có test widget (`schedule_screen_test`) và e2e `SHIFT_HAS_ORDERS`. Kiểm trên máy cùng US3 (chia đơn theo lịch). |
| 6. Mất mạng, khởi động lạnh | Đạt. Dải "Chưa có mạng · số liệu lúc 10:26", lịch đúng bản đã lưu; Gửi báo "Cần có mạng để gửi lịch". |

## T018 - Seed (2026-11-15)

Seed chỉ tạo một nhân viên mẫu (test seed giữ đúng một ADMIN, một COURIER), nên không có "nhiều nhân viên giả" để chừa một người. Thay vào đó: nhân viên mẫu có lịch tuần này (thứ Hai tới thứ Bảy đủ hai ca, Chủ nhật nghỉ, ghi chú thứ Tư), tuần sau để trống để thấy cảnh "chưa đăng ký". Chạy lại seed không ghi đè lịch đã sửa. `seed.e2e-spec.ts` thêm một test, 5/5 đạt (TZ=UTC).

## T019 - Trang quản lý bản release (2026-11-15)

Dựng lại máy chủ dev (`make up`, migration `20261115090000_014_work_schedule` chạy khi khởi động), `make seed`, trang quản lý `flutter build web --release`, đăng nhập Quản Lý Mẫu, khung 1440×900.

| Bước quickstart mục 2 | Kết quả |
|---|---|
| 1. Hàng 7 ngày, số người mỗi ca, người chưa đăng ký | Đạt. Tuần 9/11–15/11: T2–T7 mỗi ca 1, CN 0 tô đỏ; dòng vàng liệt kê 4 người chưa đăng ký. |
| 2. Bấm một ngày | Đạt. T4 11/11: Nhân Viên Mẫu ở cả hai ca, ghi chú "Chiều về trước 17:00", nhãn "có đơn DH000039, DH000040" (sáng) và "DH000041, DH000042, DH000043" (chiều); dòng Nghỉ và Chưa đăng ký. |
| 3. Sửa ca ngày đã khóa, nhân viên nhận thông báo | Phần sửa lưu được (bỏ ca sáng T2 16/11 của Nhân Viên Máy Thử: số ca sáng về 0 đỏ, `work_day_changes` ghi before/after và người sửa là Quản Lý Mẫu). Thông báo đẩy thuộc US4, kiểm ở T031. |
| 4. Bỏ ca đang có đơn | Đạt. Bỏ ca chiều T4 11/11 của Nhân Viên Mẫu: báo dưới bảng "Ca này đã có đơn, chia lại đơn trước rồi mới bỏ được: DH000041, DH000042, DH000043", lịch không đổi. |
| 5. Điền nhanh | Đạt. Tuần 16/11–22/11, Nhân Viên Máy Thử: mọi ngày đủ hai ca, tên rời khỏi dòng "Chưa đăng ký", thông báo nhỏ ở góc phải dưới. |

Sửa thêm trong lúc kiểm: thông báo nhỏ dời sang góc phải dưới để không che hàng sửa; nút "Điền nhanh" có chỗ cố định để nút ca các hàng thẳng cột; nhãn "chưa đăng ký tuần này" xuống dòng riêng dưới tên; ảnh đại diện một chữ đầu; lỗi bỏ ca có đơn kèm mã đơn (test mới).

## T025 - Chặn chia đơn theo lịch (2026-11-16)

Máy chủ dev dựng lại (`make up`), trang quản lý bản release. Hai đơn giả thứ Sáu 20/11: DH000148 lúc 08:30 (ca sáng), DH000149 lúc 15:00 (ca chiều). Quản lý bỏ ca chiều 20/11 của bot Nhân Viên Máy Thử (bot chỉ làm ca sáng hôm đó).

| Bước quickstart mục 3 | Kết quả |
|---|---|
| 1. Hộp chia đơn | Đạt. Chọn cả hai đơn: dòng "20/11 Ca sáng", "20/11 Ca chiều"; người đủ lịch "Có lịch" đứng đầu; người chưa gửi lịch tuần 16/11 làm mờ, nhãn vàng "Chưa đăng ký tuần này · Sửa lịch ở mục Lịch làm việc để chia"; ghi chú dưới danh sách. Chọn riêng DH000149: bot "Thiếu lịch · Không đăng ký ca chiều 20/11", không chọn được. |
| 2. Gửi thẳng `POST /orders/assign` cả hai đơn cho bot | Đạt. 409 `SCHEDULE_CONFLICT` "Nhân Viên Máy Thử không đăng ký ca của 1 đơn: DH000149 (ca chiều 20/11). Sửa lịch ở mục Lịch làm việc trước.", kèm `conflicts`; không đơn nào bị chia. Chỉ DH000148 thì chia được. |
| 3. Đổi giờ đơn đang giữ | Đạt qua API: `PATCH` DH000148 sang 15:00 trả 409 "Nhân Viên Máy Thử không đăng ký ca chiều 20/11. Sửa lịch hoặc chia lại trước.", đơn không đổi. Form đơn hiện nguyên câu này và không đóng (test widget `order_form_page_test`); chưa bấm thử trên form bản release. |

Bổ sung US1 bước 5 (chấm vàng ca có đơn) trên máy ảo: bot giữ DH000148, màn Lịch làm việc thứ Sáu 20/11 Ca sáng có chấm vàng và chữ "đã có đơn"; bấm vào báo "Đã có đơn DH000148 ca này. Báo quản lý để chia lại.", ca vẫn giữ.

Ghi nhận ngoài phạm vi: ở bảng đơn của trang quản lý, cột Cọc và cột Nhân viên sát nhau khi tên dài ("0đNhân Viên Máy T…"). Có từ trước Phase 8, chưa sửa.

## T032 - Nhắc và thông báo trên máy ảo (2026-11-16, thứ Hai)

Máy chủ dev dựng lại (`make up`, gửi qua FCM thật vì có khóa Firebase cục bộ), APK release cho máy ảo, Pixel_6 khởi động lạnh (lần đầu System UI treo màn đen, tắt máy ảo rồi khởi động lạnh lại), tài khoản bot Nhân Viên Máy Thử, app ở nền.

| Bước | Kết quả |
|---|---|
| Quickstart 2.3: quản lý sửa ngày đã khóa của bot, máy nhận thông báo | Đạt. Quản lý bỏ ca chiều thứ Bảy 21/11 lúc 13:44:10; thông báo "Lịch làm việc đã được điều chỉnh · Quản lý sửa lịch ngày 21/11" hiện trên máy sau 2,31 giây, tính cả thời gian công cụ đọc máy ảo (SC-004: dưới 1 phút). |
| Quickstart 4: bấm thông báo | Đạt. Mở thẳng màn Lịch làm việc, tab Tuần này 16/11–22/11; thứ Bảy 21/11 còn Ca sáng, ghi chú "Quản lý đổi: chiều nghỉ". |
| Nhắc 08:00 Chủ nhật | Hôm nay là thứ Hai nên không thử trên máy. Có e2e `schedule-reminder.e2e-spec.ts` với giờ giả: 07:59 không nhắc; 08:00 nhắc đúng nhân viên đang hoạt động chưa gửi lịch tuần sau; khởi động lại lúc 08:05 không gửi lần hai; máy chủ bật lần đầu lúc 09:30 vẫn nhắc bù; 12:00, thứ Hai, thứ Bảy không nhắc. |

Máy chủ e2e mặc định `SCHEDULE_REMINDERS=off` để nhắc không chen vào test khác (ví dụ `schedules.e2e` dùng giờ giả Chủ nhật 09:00); chỉ test nhắc bật lên.
