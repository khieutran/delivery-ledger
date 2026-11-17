# UI Contract: Phase 8 (014-work-schedule)

Theo bản mẫu đã duyệt `mock/lich-lam-viec.html`. Khóa (`Key`) dùng cho test widget và kiểm trên máy ảo.

## App nhân viên

### Tab Khác (`more_page.dart`, sửa)

- Mục `more-schedule` "Lịch làm việc" đứng đầu khối tra cứu (trên Thông báo). Màn Giao Hàng không đổi.

### Lịch làm việc (`features/schedule/presentation/screens/schedule_screen.dart`, mới)

- Đầu màn: "Lịch làm việc", dòng phụ "Ca sáng trước 12:00 · ca chiều từ 12:00. Đổi được tới 12:00 hôm trước".
- Hai tab `schedule-week-this` "Tuần này" và `schedule-week-next` "Tuần sau" kèm khoảng ngày; mở mặc định Tuần sau.
- Dòng trạng thái: "Đã gửi lúc HH:mm dd/MM" hoặc "Chưa gửi"; bên phải "N ca" hoặc "Nghỉ cả tuần".
- Hai nút `schedule-all` "Chọn cả tuần", `schedule-none` "Nghỉ cả tuần" (chỉ đổi ngày chưa khóa; "Nghỉ cả tuần" không bỏ ca đang có đơn). Ẩn khi cả tuần đã khóa.
- Mỗi ngày `schedule-day-<yyyy-mm-dd>`:
  - Tiêu đề "T2 16/11", bên phải "Đổi được tới 12:00 15/11" hoặc "Đã khóa · muốn đổi, báo quản lý" (biểu tượng khóa).
  - Hai ô `shift-<date>-morning` "Ca sáng / trước 12:00", `shift-<date>-afternoon` "Ca chiều / từ 12:00". Chọn thì nền xanh đậm. Ô đang có đơn có chấm vàng, dòng phụ "đã có đơn"; bấm bỏ thì báo "Đã có đơn DH… ca này. Báo quản lý để chia lại."
  - Ô ghi chú `note-<date>` (≤ 200 ký tự). Ngày khóa: chỉ xem.
- Nút `schedule-send` "Gửi lịch" / "Gửi lại lịch" / "Tuần này đã khóa" (tắt). Gửi xong báo "Đã gửi lịch, có hiệu lực ngay". Máy chủ trả `SCHEDULE_STALE` thì tải lại và báo "Quản lý vừa sửa lịch, xem lại rồi gửi".
- Mất mạng: hiện bản lưu kèm `info-offline` "Chưa có mạng · số liệu lúc HH:mm"; bấm Gửi báo "Cần có mạng để gửi lịch".
- Bấm thông báo đẩy `schedule?week=<thứ Hai>` thì mở thẳng màn này đúng tuần.

## Trang quản lý

### Lịch làm việc (`features/schedule/presentation/screens/schedule_page.dart`, mục mới ở thanh trái, sau Thông báo)

- Thanh tuần: nút ‹ ›, nhãn "Tuần 16/11–22/11"; bên phải "Chưa đăng ký tuần này: <tên, …>" (vàng) hoặc "Mọi người đã đăng ký".
- Hàng 7 ô ngày `schedule-day-<date>`: "T2 16/11", "Ca sáng N", "Ca chiều N" (0 tô đỏ). Ô đang chọn có viền đậm; mặc định chọn hôm nay nếu thuộc tuần, không thì thứ Hai.
- Chi tiết ngày `schedule-detail`:
  - Hai cột "Ca sáng (trước 12:00 · N người)" và "Ca chiều (từ 12:00 · N người)": tên từng người, ghi chú, nhãn "có đơn DH…" nếu đang có đơn ca đó; không ai thì "Chưa có ai" (đỏ).
  - Dòng "Nghỉ: …" và "Chưa đăng ký: …".
  - Phần gập "Sửa lịch ngày này (sửa được cả ngày đã khóa với nhân viên)": mỗi nhân viên một dòng, hai nút `edit-<userId>-morning`, `edit-<userId>-afternoon`, ô ghi chú; người chưa đăng ký có link `fill-<userId>` "Điền nhanh: đủ 2 ca cả tuần". Mỗi lần bấm là lưu ngay, báo "Đã lưu lịch … ; nhân viên nhận thông báo". Lỗi `SHIFT_HAS_ORDERS` hiện ngay dưới bảng kèm mã đơn.
- Không tràn ở 1280×800.

### Hộp chia đơn (`assign_dialog.dart`, sửa)

- Dòng các ca của đơn đang chọn ("16/11 Ca sáng", "16/11 Ca chiều").
- Mỗi nhân viên: nhãn `Có lịch` (xanh), `Thiếu lịch` (đỏ, lý do "Không đăng ký ca chiều 16/11"), `Chưa đăng ký tuần này` (vàng, lý do "Sửa lịch ở mục Lịch làm việc để chia"). Người có lịch xếp trước; người khác làm mờ, không chọn được.
- Ghi chú dưới danh sách: "Người không có lịch đúng ca không chọn được. Muốn chia, sửa lịch của họ ở mục Lịch làm việc trước."
- Máy chủ vẫn trả `SCHEDULE_CONFLICT` (ví dụ lịch vừa đổi): hiện lỗi, tải lại danh sách.

### Form đơn (`order_form_page.dart`, sửa)

- Lưu đơn đang giữ mà đổi ngày giờ sang ca người giữ không đăng ký: hiện lỗi `SCHEDULE_CONFLICT` "Nhân viên … không đăng ký ca chiều 16/11. Sửa lịch hoặc chia lại trước."
