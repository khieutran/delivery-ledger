# Kiểm chứng Phase 5: Chạy chuyến giao thật

Trạng thái: **đã kiểm bằng test tự động; chưa chạy thật** trên Chrome, máy ảo và máy Android thật. Chủ dự án hẹn lúc khác vì máy đang bận (2026-11-09). Các bước chạy thật (T041, phần quickstart của T042, T043) chờ chủ dự án báo.

## Giao diện so với thiết kế đã duyệt

Chưa đối chiếu bằng ảnh chụp (T041 chờ chạy thật). Những thay đổi giao diện đã biết:

| Màn | Thay đổi |
|---|---|
| App, thẻ ở mục Đơn lên tuyến | Thêm nút Xuất phát (đơn đầu chưa tới nổi bật, màu xanh lá), Tới nơi, Hủy xuất phát, nhãn "Đang tới · xuất phát HH:mm", "Đã tới HH:mm · N km", Xem ảnh, Sửa km, "Chưa đồng bộ"; nằm trên nút Lên/Xuống/kéo, cùng khuôn thẻ đã duyệt |
| App, hộp thoại mới | Giải thích trước khi xin quyền vị trí; hỏi mở Chỉ đường sau Xuất phát; màn xác nhận Tới nơi (ảnh, km GPS, ô km); hỏi lại khi đăng xuất lúc đang chạy |
| Web, mục Đơn hàng | Năm ô trạng thái đã duyệt giữ nguyên; thêm ô chọn "Chạy đơn" (Đang tới, Đã tới, Sắp trễ, trễ) cạnh ô chọn nhân viên; dấu trạng thái mới "Đi" (Đang tới), "Tới" (Đã tới); nhãn viền son Sắp trễ, Trễ, Tới trễ N phút dưới dấu trạng thái |
| Web, tuyến của nhân viên | Mỗi điểm dừng thêm dòng giờ chạy, km "N km (GPS M km)", nhãn trễ, nút Xem ảnh (có Mở vị trí chụp) và Sửa km |
| Web, Cài đặt | Thêm ô "Cảnh báo trễ trước giờ hẹn (phút)" |

Không màn nào của thiết kế đã duyệt bị ẩn. Tab Thu Nhập vẫn ẩn tới Phase 6.

## Test tự động (`make check` đạt cả 6 phần)

| Phần | Kết quả |
|---|---|
| Backend (Jest e2e trên PostgreSQL thật) | 48 bộ, 363 test: schema lượt chạy, xuất phát, điểm, tới nơi kèm ảnh, hủy, gửi lại không trùng, chia lại hoặc hủy đơn đang chạy, sửa km, cảnh báo trễ, ảnh, xóa dữ liệu hết hạn, bảng quyền cho 7 route mới |
| App nhân viên | 122 test: hàng chờ, tính km GPS, bộ điều khiển chạy đơn, nút trên thẻ, nhắc trễ, màn 320 điểm chữ 1,5 lần |
| Trang quản lý | 117 test: lọc và nhãn mới, tuyến có km và ảnh, sửa km, Cài đặt cảnh báo trễ, lịch sử đơn |
| Package dùng chung | 113 test, gồm tải ảnh kèm token |

## Thay đổi so với plan trong lúc làm

1. Backend nhận yêu cầu tới 3 MB (trước 2 MB): ảnh 1,5 MB gửi dạng base64 dài khoảng 2,1 MB.
2. Không khai báo quyền `CAMERA`: app mở máy ảnh của hệ thống, khai báo mà chưa cấp thì Android chặn mở máy ảnh.
3. Phần chạy đơn của app nằm trong tính năng `assigned_orders` thay vì tính năng riêng, đúng chuẩn cấu trúc 1.7.
4. Chia đơn và bỏ chia theo lô: đơn Đã tới nằm trong `skipped` với lý do `ARRIVED` thay vì trả 409.
5. Lượt đã đóng vẫn nhận điểm gửi bù (bỏ mốc 10 phút) để giữ đủ quãng đường khi đơn bị lấy lại lúc nhân viên mất mạng.
6. Trang quản lý thêm `url_launcher` để mở vị trí chụp; core thêm `HttpApiClient.bytes()` để tải ảnh kèm token.
7. Bộ lọc Chạy đơn trên web là ô chọn riêng: thêm ba ô vào cụm trạng thái làm thanh lọc rời khỏi hàng tiêu đề đã duyệt.
8. Bốn task sửa km (T022–T025) viết lúc tạm dừng chạy test nên không quan sát được bước test đỏ trước khi viết code; test đã xanh khi chạy lại.

## Chờ chạy thật

- `quickstart.md` bước 1–11 trên Chrome và máy ảo (`scripts/emulator-route.sh` giả lập đường đi), chụp ảnh vào `screens/`, đo thời gian quản lý thấy trạng thái mới (SC-006).
- Nhắc trễ hiện đúng giờ khi app tắt và sau khi khởi động lại máy (SC-003); chế độ báo thức chính xác hay gần đúng trên máy thật.
- Bước 12: một chặng thật ngoài đường trên máy Android của chủ dự án, so km với Google Maps (SC-002, lệch ≤ 10%).
