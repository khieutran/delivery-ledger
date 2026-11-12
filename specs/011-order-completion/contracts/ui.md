# Contract: giao diện Phase 6

## App nhân viên

- **Thẻ tab Đang giao** (`DeliveryCard`): `ARRIVED` thiếu ảnh → nút chính `Ảnh báo cáo` (key `primary-report-<id>`); đủ ảnh → `Hoàn thành đơn` (`primary-complete-<id>`); `COMPLETED` → nhãn `done-tag-<id>` "Hoàn thành HH:mm · công 120.000đ", không có hàng nút, không kéo được. Số "Đã giao" ở đầu tab đếm đơn `COMPLETED`; "Chờ giao" gồm cả `ARRIVED`.
- **Màn Ảnh báo cáo** (`ReportPhotosScreen`): ô `photo-slot-before`, `photo-slot-after`, `photo-slot-overview`, `photo-slot-extra-1/2`; mỗi ô: chụp, xem lớn, chụp lại; dòng `photos-missing` "Còn thiếu: …"; nút `photos-next` "Tiếp: Thanh toán" chỉ bật khi đủ ba ô bắt buộc.
- **Màn Thanh toán** (`PaymentScreen`): khối giá đơn, tiền cọc, `due-amount` "Còn phải thu"; lựa chọn `pay-cash`, `pay-transfer`, `pay-none` (chỉ khi còn phải thu 0); tiền mặt: ô `cash-amount` điền sẵn, ô `cash-note` bắt buộc khi lệch; chuyển khoản: mã `vietqr`, ngân hàng, số tài khoản, tên, số tiền, nội dung = mã đơn, ô `transfer-photo` bắt buộc; chưa cài tài khoản thì `pay-transfer` tắt kèm "Công ty chưa cài tài khoản nhận tiền". Nút `complete-confirm` "Xác nhận hoàn thành" hỏi lại một lần.
- **Ca làm** (`ShiftScreen`, mở từ tab Khác `more-shift` và từ nút `shift-open` ở đầu tab Đang giao khi tab không còn đơn): danh sách đơn chưa chốt; ba số `shift-cash` "Tiền mặt đã nhận", `shift-wage` "Tiền công", `shift-due` "Tiền phải nộp" hoặc "Công ty trả bạn"; nút `shift-close` "Chốt ca" tắt kèm lý do (`Còn N đơn đang giao…`, `Còn N đơn chưa gửi…`, `Chưa có đơn hoàn thành`); lịch sử ca với nhãn "Chờ đối soát" / "Đã đối soát".
- Không có ô hay chữ "tip" ở bất kỳ màn nào.
- Vùng bấm ≥ 44 điểm; màn 320 điểm chữ 1,5 lần không tràn; tiền định dạng `1.000.000đ`.

## Trang quản lý

- **Chi tiết đơn**: mục `completion-section`: ảnh có nhãn Trước/Sau/Toàn cảnh/Thêm, ảnh chuyển khoản; cách trả, tiền, ghi chú; phí đơn, phí km, tổng công, mức giá; ca; phiếu.
- **Đối soát** (`ReconciliationPage`, menu "Đối soát"): lọc nhân viên, khoảng ngày; bảng đơn hoàn thành chưa đối soát có ô tick (`recon-check-<id>`), tick tất cả; nhãn "Nhân viên chưa chốt ca"; thanh tổng `recon-summary` (gọi preview); nút `recon-create` mở hộp thoại: ô đã đối chiếu chuyển khoản, `recon-received` điền sẵn phải nộp, ghi chú khi lệch.
- **Phiếu đối soát**: danh sách, chi tiết phiếu kèm đơn.
- **Ca làm**: không còn tab riêng (chủ dự án chốt 2026-11-12); đơn chờ đối soát nhóm theo ca, đầu nhóm `recon-shift-<id>` ghi nhân viên, giờ chốt, tiền ca phải nộp, ô `recon-shift-check-<id>` chọn cả ca; đơn chưa vào ca ở nhóm `recon-unshifted`.
- **Cài đặt** (lưới hai cột, chủ dự án chốt 2026-11-12): hàng trên là Công ty và Tài khoản nhận tiền (ô nhập bên trái, mã VietQR mẫu 10.000đ bên phải) cạnh nhau; hàng dưới là Bảng giá công trải ngang: mức đang áp dụng, nút `rate-add` mở hộp thoại thêm mức mới, bảng lịch sử có nhãn Đang áp dụng / Sắp áp dụng.
