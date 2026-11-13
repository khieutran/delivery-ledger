# Quickstart: Tab Thu nhập và tab Giao hàng (Phase 012)

## Chuẩn bị

1. `make up` (máy chủ mới), dữ liệu giả: tài khoản nhân viên thử, 2 ca đã chốt trong tháng (một ca đã đối soát), hôm nay 2 đơn chờ giao.
2. Máy ảo khởi động lạnh, cài bản thật (`make apk HOST=10.0.2.2` hoặc bản hiện có), đăng nhập tài khoản thử. Trước mỗi lần chạm kiểm `mCurrentFocus`, không bấm Back.
3. Đối chiếu từng màn với `mock/thu-nhap.html`.

## 1. Tab Giao hàng (US3, US4)

1. Thanh đáy ba tab Giao Hàng, Thu nhập, Khác; mở app ở Giao Hàng.
2. Tab trên "Giao hàng (n)"; mục "Đang giao · 2" mở, "Đã giao · 0" thu gọn; không có nút Chốt ca.
3. Hoàn thành một đơn (ảnh báo cáo, tiền mặt): thẻ rời Đang giao, số thành 1 và 1; mở "Đã giao" thấy thẻ Hoàn thành kèm công.
4. Tắt mạng, hoàn thành đơn còn lại: chuyển ngay sang Đã giao; mục Đang giao hiện "Đã giao hết đơn hôm nay".
5. Tắt hẳn app, mở lại: Đang giao mở, Đã giao thu gọn.
6. Tab Khác không còn mục Ca làm.

## 2. Thu nhập · Ngày (US1)

1. Còn mạng tắt: Ca đang mở hiện số lần tải trước, dòng "Chưa có mạng"; đơn chưa gửi ghi "công tính sau khi gửi"; Chốt ca tắt "Còn 1 đơn chưa gửi…".
2. Bật mạng, kéo để làm mới: ba số khớp máy chủ (tính tay: tiền mặt − công); đầu màn ghi "chờ chốt ca"; Chốt ca bật.
3. Chốt ca: hỏi lại; ca hiện ở "Ca đã chốt trong ngày" (Chờ đối soát); ba số của ca mở về 0; nhãn "chờ chốt ca" mất.
4. Bấm ‹: ngày trước hiện đơn, công, ca; không có Chốt ca; › tắt ở hôm nay.

## 3. Thu nhập · Tháng (US2)

1. Trước bước 2.3: tổng tháng không gồm đơn hôm nay; ô "Chờ chốt ca"; ngày hôm nay viền nét đứt.
2. Sau khi chốt ca: ngày hôm nay tròn xanh; tổng, ngày làm, đơn tăng đúng bằng ca vừa chốt.
3. Bấm một ngày tròn xanh: sang tab Ngày của ngày đó; bấm một ca trong danh sách: sang ngày chốt.
4. Chọn tháng trước: số và lịch của tháng đó; tháng sau tháng hiện tại không bấm được.
5. Màn 320 điểm, chữ 1,5 lần: không tràn.

## 4. Cổng chất lượng

- `make check` 6 phần đạt; test liên quan chạy thêm với `TZ=UTC`.
- e2e `income.e2e-spec.ts` và bảng phân quyền đạt.
