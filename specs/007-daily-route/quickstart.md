# Quickstart: Kiểm chứng Phase 4

Chuẩn bị: `make up`, có đơn mẫu, máy ảo Android có app Google Maps, app nhân viên đăng nhập `0900000002`.

1. Trang quản lý, mục Cài đặt: nhập tên công ty, địa chỉ "1 Nguyễn Huệ, Quận 1", ngưỡng 60, lưu. Ngưỡng 10 hoặc địa chỉ trống báo lỗi cạnh trường.
2. Chia cho `0900000002` ba đơn cùng một ngày lúc 9:00, 9:40, 14:00 ở ba quận khác nhau.
3. App, mục Theo ngày của ngày đó: ba đơn đánh số 1–3; giữa đơn 1 và 2 có "Sát giờ: cách 40 phút"; trạng thái "Chưa chốt".
4. Bấm Chỉ đường ở đơn 1: Google Maps mở chặng công ty → đơn 1. Ở đơn 2: đơn 1 → đơn 2. Ở đơn 3: đơn 2 → đơn 3.
5. Bấm Xem cả tuyến: Maps mở công ty → 1 → 2 → 3.
6. Kéo đơn 3 lên vị trí 2, bấm Chốt tuyến: nhãn "Đã chốt lúc …"; chặng của đơn 3 đi từ đơn 1. Trang quản lý, tuyến của nhân viên ngày đó: đúng thứ tự mới, đã chốt, có cảnh báo Sai thứ tự giờ.
7. Trang quản lý đổi giờ đơn 2 và chia thêm một đơn cùng ngày: app tải lại, tuyến "Cần chốt lại" kèm hai lý do; đơn mới chen theo giờ.
8. Từ cảnh báo sát giờ bấm Từ chối: hộp từ chối có lý do gợi ý sẵn; gửi xong đơn rời tuyến.
9. Tắt mạng, mở tuyến: thấy tuyến lần tải trước; bấm Chốt tuyến báo cần có mạng.
10. `make check` đạt; chạy `make check` ba lần liền không lần nào treo.

## Bản điều chỉnh 2026-11-09 (US5)

11. Chia cho `0900000002` ba đơn cùng ngày A, B, C. Mục Chờ liên hệ: thẻ không còn chữ "Đã chia", góc phải có icon điện thoại xanh lá, dưới là Maps, đáy có Từ chối và Đã liên hệ. Mục Đơn lên tuyến của ngày đó trống.
12. Maps ở A: công ty → A. Bấm Đã liên hệ ở A: A rời mục chờ, là đơn 1 ở Đơn lên tuyến. Maps ở B: A → B.
13. Tắt mạng, bấm Đã liên hệ ở B: B là đơn 2 kèm "Chưa đồng bộ"; Maps ở C: B → C. Bật mạng: B đồng bộ, tuyến trên trang quản lý có A, B; C chưa có.
14. Chốt tuyến, rồi Đã liên hệ ở C: C nối cuối là đơn 3, tuyến "Cần chốt lại · Có 1 đơn mới".
