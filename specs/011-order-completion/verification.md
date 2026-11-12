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

## US4 - Phiếu đối soát (2026-11-12)

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| e2e `reconciliations.e2e-spec.ts` | 10 test: preview đúng tổng (tiền mặt, chuyển khoản, công, phải nộp, đơn chưa vào ca); phiếu số tăng dần, đơn gắn phiếu, sự kiện RECONCILED, ca Đã đối soát khi đủ đơn; gửi lặp cùng mã ra một phiếu; đơn đã có phiếu thì từ chối cả phiếu (409 kèm danh sách); đơn chưa hoàn thành 400; lệch không ghi chú 400; chưa xác nhận đối chiếu chuyển khoản 400; phải nộp âm; danh sách và chi tiết phiếu; lọc `reconciled`, `GET /shifts`; chỉ quản lý | — |
| Test web | 8 test trang Đối soát (lọc, tick, tick tất cả, chọn cả ca, thanh tổng từ máy chủ, hộp thoại tạo phiếu, phải nộp âm, danh sách và chi tiết phiếu, màn hẹp) | — |
| Chủ dự án thử trên trang quản lý | Tạo phiếu số 1 lúc 09:03 cho 5 đơn của ca 11/11: phải nộp 3.480.000đ, thực nhận 3.480.000đ; app nhân viên ghi ca đó "Đã đối soát" | — |
| Nhóm theo ca (máy ảo + trang quản lý) | Hoàn thành DH000132, DH000133, chốt ca 11:16 (2 đơn, 2.000.000 / 220.000 / 1.780.000đ); trang Đối soát hiện nhóm "Nhân Viên Máy Thử · chốt ca 12/11/2026 11:16 · 2 đơn · tiền phải nộp cả ca 1.780.000đ" với nút Chọn cả ca | `screens/shift-second-before-close.png`, `screens/admin-reconciliation-by-shift.png` |

Lỗi tìm thấy khi chủ dự án thử và đã sửa: màn Đơn hàng không tải được vì dòng đơn Hoàn thành trong danh sách thiếu `completedAt` (thêm test tái hiện ở máy chủ và trang quản lý, commit `c00a6f9`).

Ghi nhận còn để sau: dòng đơn trong Đối soát ghi lặp "Tiền mặt · Tiền mặt 1.000.000đ" (cách trả và nhãn số tiền).

## US5 - Cài đặt (2026-11-12)

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| e2e `wage-rates.e2e-spec.ts` | 5 test: mức mặc định là mức hiện tại; mức từ ngày mai không đổi hôm nay, lịch sử mới nhất trước; mức từ hôm nay áp ngay, cùng ngày mức sau thắng; chặn ngày đã qua, ngày sai, số âm, số lẻ, km quá một chữ số thập phân; chỉ quản lý | — |
| Bảng giá không đổi đơn cũ (SC-004) | `wages.e2e-spec.ts`: thêm mức hiệu lực ngày mai, đơn hôm nay giữ 120.000đ, đơn ngày mai 152.000đ | — |
| Test web | Trang Cài đặt: lưới hai cột, tài khoản nhận tiền (chọn ngân hàng, kiểm số tài khoản, chữ in hoa, mã mẫu), bảng giá (bảng lịch sử, Đang/Sắp áp dụng, hộp thoại thêm mức, chặn số sai, không chọn được ngày đã qua) | `screens/admin-settings-grid.png` |
| Chủ dự án thử trên trang quản lý | Đã thử mục Cài đặt; yêu cầu đổi bố cục một cột sang lưới hai cột (đã làm, commit `edc6297`) | — |

## Tiêu chí thành công

| Tiêu chí | Kết quả |
|---|---|
| SC-001 Một đơn đi trọn luồng | Đạt một phần trong hệ thống: các đơn của ca 11/11 đi từ tạo đơn, chia, hoàn thành, công, chốt ca tới phiếu đối soát số 1 mà không ghi chép ngoài hệ thống. Bước Xuất phát, Tới nơi của các đơn thử được đặt thẳng trong DB dev (chạy đơn đã kiểm ở Phase 5); chưa chạy một đơn nối liền cả hai phase trên máy thật |
| SC-002 Đủ 3 ảnh tới Hoàn thành dưới 30 giây (tiền mặt) | Đạt: DH000133 trên máy ảo, bấm Tiếp → Tiền mặt → Xác nhận → Hoàn thành tới khi máy chủ có bản hoàn thành: 23 giây (gồm 3–4 giây máy ảo đọc màn trước mỗi lần bấm). Máy chủ ghi nhận 1 giây sau khi bấm Hoàn thành |
| SC-003 Biên tiền FR-015 có test | Đạt: `wage-calculator.spec.ts` (0 m, đúng 15 km, 15,001 km, thiếu km, làm tròn), `wages.e2e-spec.ts` (đơn đầu tuyến hoàn thành sau, đổi bảng giá đúng ngày), `completions.e2e-spec.ts` (giá bằng cọc → Không thu thêm), `shifts.e2e-spec.ts` và `reconciliations.e2e-spec.ts` (phải nộp âm). Đơn đầu tuyến bị hủy không xảy ra được vì đơn Hoàn thành bị khóa (research R2) |
| SC-004 Đổi bảng giá không đổi đơn đã hoàn thành | Đạt: test ở US5 |
| SC-005 Mất mạng, có mạng lại trong 30 giây có đúng 1 bản | Đạt: 13 giây (US1) |
| SC-006 Chốt ca ba số đúng, kể cả tiền mặt nhỏ hơn công | Đạt: máy ảo 2 ca (5 đơn 4.000.000 / 520.000 / 3.480.000đ; 2 đơn 2.000.000 / 220.000 / 1.780.000đ); test phải nộp âm |

## Giao diện thay đổi so với bản đã duyệt

- App nhân viên: thẻ ghi "Đã tới" thay cho "Đã giao" sau Tới nơi; "Đã giao" đầu tab đếm đơn Hoàn thành; nhân viên thấy giá đơn và còn phải thu; nút Chốt ca thay chỗ Cả tuyến khi đã giao hết; tab Khác thêm mục Ca làm.
- Trang quản lý, Đơn hàng: mặc định lọc đơn giao hôm nay; thanh lọc gom thành menu Ngày, Trạng thái (gồm cả chạy đơn), Nhân viên, Quận, Sắp xếp và nút Xóa lọc, thay cho năm nút trạng thái, ô Chạy đơn, hàng chip quận và nút bỏ lọc ngày (`screens/admin-orders-filter-menu.png`); bánh xe chuột cuộn bảng êm; nền vân rạn, dải sen lát từ ảnh vẽ sẵn (nhìn như cũ).
- Trang quản lý, Đối soát: không có tab Ca làm riêng, đơn chờ nhóm theo ca (chủ dự án chốt 2026-11-12).
- Trang quản lý, Cài đặt: lưới hai cột; mã VietQR mẫu không còn dòng chữ ngân hàng bên dưới vì đã có ô nhập cạnh bên; thêm mức giá qua hộp thoại thay vì ô nhập mở sẵn.

## Cổng chất lượng

`make check` 6 phần đạt (secrets, pub, mobile, admin, core, backend) trước commit `cf6c6ae`.
