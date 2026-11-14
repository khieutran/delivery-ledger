# UI: App nhân viên (Phase 012)

Bản mẫu đã duyệt: `../mock/thu-nhap.html`. Cùng họ giao diện hiện có (đầu màn nền trời xanh, chữ serif, thẻ bo tròn). Vùng bấm ≥ 44 điểm; màn 320 điểm, chữ 1,5 lần không tràn; tiền dạng `1.000.000đ`; không có chữ "tip".

## Thanh tab đáy (`HomeShell`)

Ba tab: `tab-orders` "Giao Hàng", `tab-income` "Thu nhập", `tab-more` "Khác". Mở app chọn Giao Hàng.

## Giao Hàng → tab trên `Giao hàng (n)` (đổi tên từ Đang giao)

- Dòng ngày và nút `whole-route` Cả tuyến như cũ; **không còn** nút `shift-open`.
- Tiêu đề mục `section-going` "Đang giao · N" (mở sẵn), các thẻ chưa Hoàn thành, kéo đổi thứ tự như cũ.
- Mục Đang giao trống: ô `all-delivered` "Đã giao hết đơn hôm nay", câu "Chốt ca ở tab Thu nhập" (bấm chuyển tab).
- Tiêu đề mục `section-done` "Đã giao · M" (thu gọn sẵn), bên phải tổng công các đơn đã có công; mở ra là thẻ Hoàn thành theo giờ hoàn thành, không kéo được.
- Bấm tiêu đề mục để mở/thu gọn; không lưu sang lần mở app sau.

## Thu nhập (`IncomeScreen`)

Hai tab con `income-day` "Ngày" (chọn sẵn) và `income-month` "Tháng".

### Ngày

- Đầu màn: "Công hôm nay" (hoặc "Công ngày dd/MM") và số lớn; khi ngày còn đơn chưa chốt ca ghi "· chờ chốt ca"; bên phải số đơn hoàn thành.
- Dòng ngày `income-prev` ‹ "Hôm nay, dd/MM/yyyy" / thứ, ngày; ngày âm lịch › `income-next` (tắt ở hôm nay).
- Hôm nay: khối `open-shift` "Ca đang mở" với `shift-cash` "Tiền mặt đã nhận", `shift-wage` "Tiền công", `shift-due` "Tiền phải nộp" (âm: "Công ty trả bạn"), thanh chia công giữ lại / nộp công ty, nút `shift-close` "Chốt ca (N đơn)" tắt kèm lý do như Phase 6, hỏi lại trước khi chốt.
- Khối "Đơn hoàn thành" (nhãn số đơn · tổng công, nét đứt "chờ chốt ca" khi còn đơn chưa chốt): mỗi dòng số thứ tự, khách, mã, phần tách "Đơn đầu/Đơn sau X + km Y (Z km)", công; đơn chưa gửi "công tính sau khi gửi". Không có cách trả, tiền thu.
- Khối "Ca đã chốt trong ngày": dòng thời gian giờ chốt, số đơn, công, nhãn Chờ đối soát / Đã đối soát.

### Tháng

- Đầu màn: "Tổng tháng N" và số lớn; góc phải chọn năm.
- Hàng chọn tháng `month-<m>` (6 tháng gần nhất; tháng sau tháng hiện tại tắt).
- Ô `pending-box` "Chờ chốt ca: N đơn · công tạm X — Chốt ca xong mới cộng vào tháng" (chỉ khi có).
- Thẻ số liệu: Ngày làm, Đơn hàng, Phí đơn, Phí km.
- Lịch `month-calendar` (T2…CN): ngày `CLOSED` tròn xanh đặc, `PENDING` viền nét đứt, hôm nay có vòng; chú thích ba kiểu; bấm ngày có đơn (`cal-day-YYYY-MM-DD`) → tab Ngày của ngày đó.
- Danh sách "Ca đã chốt" của tháng (ngày · giờ · số đơn, công, nhãn đối soát); bấm ca → tab Ngày của ngày chốt.

### Mất mạng

Dòng `income-offline` "Chưa có mạng · số liệu lúc HH:mm" trên bản lưu; không có bản lưu thì trạng thái lỗi có nút Thử lại. Kéo xuống để làm mới.

## Khác

Bỏ mục `more-shift` Ca làm; các mục khác giữ nguyên.
