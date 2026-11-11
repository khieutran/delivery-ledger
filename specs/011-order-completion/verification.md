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

## US3 - Chốt ca (2026-11-11, máy ảo, bản thật, tài khoản thử giả 0900000021)

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| e2e `shifts.e2e-spec.ts` | 5 test: ba tổng trước khi chốt, chặn khi còn đơn đang giao (409 kèm số đơn), chặn khi chưa có đơn, chốt khóa số và gửi lặp chỉ một ca, đơn ngày mai không chặn, tiền phải nộp âm, chốt ca thứ hai trong ngày, chỉ nhân viên | — |
| App, test widget | 6 test màn Ca làm + 2 test nút Chốt ca trên tab Đang giao | — |
| Nút Chốt ca | Khi mọi đơn hôm nay đã Hoàn thành, nút Chốt ca thay chỗ Cả tuyến; còn đơn Đã tới thì chưa có | — |
| Màn Ca làm trước khi chốt | 5 đơn; tiền mặt 4.000.000đ, công 520.000đ (DH000092 đầu tuyến 120.000đ + 4 × 100.000đ), phải nộp 3.480.000đ | `screens/shift-before-close.png` |
| Chốt ca | Hỏi lại "Chốt ca với 5 đơn?"; máy chủ có đúng 1 ca (5 đơn, 4.000.000 / 520.000 / 3.480.000), 5 dòng công khóa vào ca; lịch sử ghi "Chờ đối soát" | `screens/shift-closed.png` |

Ghi chú dữ liệu thử: 3 đơn hoàn thành từ lúc chạy thử US1 (trước khi có phần tính công) chưa có dòng công; khi hoàn thành 2 đơn mới, máy chủ tính lại cả ngày nên tạo đủ dòng công cho cả 5 đơn. Trên bản phát hành thật migration và code tính công đi cùng nhau nên không có đơn hoàn thành thiếu công. 17 đơn còn lại của tài khoản thử được bỏ chia qua API quản lý để tab Đang giao hết đơn.

Lưu ý quy trình: lần chạy test e2e chốt ca đầu tiên "5 failed" là do test DB đang tắt, không phải do thiếu code, nên phần này chưa quan sát được test đỏ đúng lý do theo TDD; các test gọi đường dẫn chưa tồn tại lúc đó.
