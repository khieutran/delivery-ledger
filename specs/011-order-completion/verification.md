# Verification: Hoàn thành đơn, thu tiền và tính công (Phase 6)

## US1 - Hoàn thành đơn (2026-11-11, máy ảo Pixel_6, bản thật, tài khoản thử giả 0900000021)

Dữ liệu: 3 đơn hôm nay giá 1.000.000đ, cọc 0, chuyển sang Đã tới trực tiếp trong DB dev (không có lượt chạy nên thẻ ghi "Không có GPS"). Tài khoản nhận tiền giả Vietcombank 0123456789 CONG TY MAU.

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| Thẻ Đã tới | Màu đang giao, dòng "Đã tới", nút "Ảnh báo cáo" | — |
| Ảnh báo cáo | Ba ô bắt buộc có nhãn + hai ô thêm; chụp bằng máy ảnh máy ảo; "Còn thiếu: …" đổi theo ô; nút Tiếp chỉ bật khi đủ | `screens/report-photos.png` |
| Tắt hẳn app giữa chừng | Mở lại còn Ảnh trước đã chụp | — |
| Tiền mặt (DH000092) | Điền sẵn 1.000.000đ; hỏi lại; thẻ "Hoàn thành 21:31"; máy chủ `COMPLETED`, CASH 1.000.000đ, 3 ảnh | `screens/card-completed.png` |
| Chuyển khoản (DH000094) | VietQR đúng ngân hàng, số tài khoản, tên, 1.000.000đ, nội dung DH000094; bắt ảnh chuyển khoản; máy chủ TRANSFER, transfer 1.000.000đ, ảnh BEFORE/AFTER/OVERVIEW/TRANSFER | `screens/payment-transfer-vietqr.png` |
| Mất mạng (DH000095) | Thẻ đổi ngay "Hoàn thành 21:45 … Chưa đồng bộ"; bật mạng → máy chủ có đúng 1 bản sau 13 giây (SC-005 < 30 giây), nhãn Chưa đồng bộ mất | `screens/card-completed-unsynced.png` |

Lỗi tìm thấy khi chạy máy ảo và đã sửa: thẻ Hoàn thành thiếu giờ vì `GET /me/route` không kèm bản hoàn thành (tab Đang giao đọc đơn từ tuyến). Thêm test tái hiện trong `completions.e2e-spec.ts`, sửa `routes.service.ts`.

Thay đổi so với phase trước: nhân viên thấy giá đơn và còn phải thu (trước đây ẩn giá) để thu tiền khách, theo spec US1 kịch bản 4; app ghi "Đã tới" thay cho "Đã giao" sau Tới nơi, "Đã giao" ở đầu tab đếm đơn Hoàn thành.

## US2 - Công giao (2026-11-11)

| Kiểm tra | Kết quả |
|---|---|
| Hàm thuần `computeWage` (FR-015) | 8 test: 0 m, đúng 15 km, 15,001 km (5đ), 18,4 km (17.000đ), 30 km, đơn đầu, thiếu km, bảng giá khác và làm tròn |
| e2e `wages.e2e-spec.ts` | 6 test: đơn đầu tuyến hoàn thành sau vẫn nhận 120.000đ, đơn kia về 100.000đ kèm sự kiện WAGE_CHANGED; thiếu km; km đã sửa; sửa km trước chốt ca thì tính lại; sau chốt ca giữ nguyên kèm ghi chú; bảng giá mới chỉ áp từ ngày hiệu lực, cùng ngày thì mức tạo sau; nhân viên và quản lý thấy công kèm mức giá |
| App | Thẻ Hoàn thành "Hoàn thành HH:mm · công 137.000đ"; bản chờ gửi ghi "công tính sau khi gửi" (app không tự tính) |
| Trang quản lý | Mục Hoàn thành có phí đơn, phí km, tổng công, mức giá áp dụng, nhãn "Thiếu km", ghi chú sau chốt ca |
