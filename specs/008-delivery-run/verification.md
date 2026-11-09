# Kiểm chứng Phase 5: Chạy chuyến giao thật

Trạng thái (2026-11-09): **đã kiểm bằng test tự động và chạy thật quickstart bước 1–11** trên máy ảo Android (khởi động lạnh) và Chrome. Chạy thử tìm ra 4 lỗi, đã sửa theo TDD (mục "Lỗi tìm thấy khi chạy thật"). **Còn chờ** bước 12 trên máy Android thật của chủ dự án (T043).

## Giao diện so với thiết kế đã duyệt (T041)

Đối chiếu bằng ảnh chụp trong `screens/` với thiết kế đã duyệt của Phase 4 (thẻ mục Đơn lên tuyến, khuôn men lam của trang quản lý).

**Không màn nào của thiết kế đã duyệt bị ẩn. Tab Thu Nhập vẫn ẩn tới Phase 6.**

| Màn | Thay đổi | Ảnh |
|---|---|---|
| App, thẻ ở mục Đơn lên tuyến | Giữ khuôn thẻ đã duyệt (số thứ tự, nút gọi xanh lá, Chỉ đường hình thoi, dòng "Từ …", Lên/Xuống/kéo). Thêm nút Xuất phát (đơn đầu chưa tới màu xanh lá, các đơn sau viền trắng), "Đang tới · xuất phát HH:mm" kèm Tới nơi và Hủy xuất phát, "Đã tới HH:mm · N km" kèm Sửa km và Xem ảnh, "Chưa đồng bộ" | `app-on-the-way.png`, `app-arrived.png`, `app-offline-unsynced.png` |
| App, hộp thoại mới | Giải thích trước khi xin quyền vị trí; hỏi mở Chỉ đường sau Xuất phát; màn Tới nơi (ảnh, km GPS, ô km); hỏi lại khi Hủy xuất phát | `app-consent.png`, `app-ask-maps.png`, `app-arrive-sheet.png`, `app-cancel-confirm.png` |
| App, dòng báo dưới tiêu đề | Thêm dòng báo "Đơn … đã bị quản lý lấy lại hoặc hủy; app đã dừng ghi quãng đường", cùng kiểu dòng báo đã có ở Phase 3 | `app-taken-notice.png` |
| App, thông báo hệ thống | Thông báo thường trực khi đang ghi quãng đường; nhắc "Còn 30 phút tới giờ hẹn đơn …" | `app-late-reminder.png` |
| Web, mục Đơn hàng | Năm ô trạng thái đã duyệt giữ nguyên; thêm ô chọn "Chạy đơn" (Đang tới, Đã tới, Sắp trễ, trễ) cạnh ô chọn nhân viên; dấu "Tới"; nhãn viền son "Trễ" dưới dấu trạng thái. Ở bề ngang 1440, hai ô chọn nằm ở dòng thứ hai, căn giữa: giống hệt ô chọn nhân viên ở Phase 4, không phải thay đổi mới | `web-filter-arrived.png`, `web-late.png` |
| Web, tuyến của nhân viên | Điểm dừng đã chạy có dòng "Xuất phát HH:mm · Tới HH:mm  N km (GPS M km)", nút Xem ảnh và Sửa km; ảnh mở trong hộp có giờ chụp và "Mở vị trí chụp" | `web-route.png`, `web-photo.png`, `web-edit-km.png` |
| Web, lịch sử đơn | Thêm các dòng xuất phát, tới nơi, hủy xuất phát, sửa km kèm lý do | `web-history.png` |
| Web, Cài đặt | Thêm ô "Cảnh báo trễ trước giờ hẹn (phút)" | (đã kiểm bằng test widget) |

## Chạy quickstart (T042)

Máy ảo Android 16 (Pixel, khởi động lạnh), APK debug trỏ `10.0.2.2:3000`, nhân viên `0900000002`, ba đơn DH000033–035 ngày 09/11; trang quản lý trên Chrome 1440×900.

| Bước | Kết quả |
|---|---|
| 1. Xuất phát lần đầu | Đạt. Đơn 1 có nút Xuất phát xanh lá; app giải thích lý do ghi vị trí trước khi xin quyền |
| 2. Đang tới, thông báo, Chỉ đường, chặn đơn 2 | Đạt. Thông báo thường trực hiện; app hỏi "Mở Chỉ đường tới DH000033?"; bấm Xuất phát đơn 2 thì báo "Đang chạy đơn DH000033. Tới nơi hoặc Hủy xuất phát đơn đó trước." |
| 3. Giả lập 2 km, chuyển ra màn hình chính giữa đường | Đạt. Ra ngoài app 40 giây giữa đường vẫn ghi đủ |
| 4. Tới nơi, chụp ảnh, sửa 2,5 | Đạt. Máy ảnh hệ thống mở; màn xác nhận hiện **2,0 km**; lưu 2,5: "Đã tới 18:25 · 2,5 km", thông báo thường trực tắt |
| 5. Trang quản lý | Đạt. Lọc Đã tới thấy DH000033; tuyến hiện "2,5 km (GPS 2,0 km)"; ảnh mở được; "Mở vị trí chụp" mở Google Maps đúng tọa độ chụp; quản lý sửa 2,8 kèm lý do, lịch sử ghi lại |
| 6. Xuất phát rồi Hủy xuất phát | Đạt. Đơn về Đã liên hệ, thông báo ghi vị trí tắt, lịch sử có RUN_CANCELLED |
| 7. Mất mạng | Đạt. Tắt Wi-Fi và dữ liệu, chạy 1 km, Tới nơi: "Chưa đồng bộ". Bật mạng: máy chủ nhận Đã tới sau **31 giây** (SC-004), 1,0 km, có ảnh; DH000034 có đúng 2 lượt (1 hủy, 1 tới nơi với 13 điểm), không trùng |
| 8. Nhắc trễ | Đạt. Giờ hẹn bây giờ + 32 phút: báo thức đặt đúng 18:43; tắt tiến trình app, đúng 18:43 hiện "Còn 30 phút tới giờ hẹn đơn DH000035 · Chưa xuất phát. Có mặt lúc 19:13." (SC-003); trang quản lý "Sắp trễ"; đổi giờ hẹn thành bây giờ − 5 phút: nhãn "Trễ" |
| 9. Đơn đang chạy bị chia lại | Đạt sau khi sửa (xem lỗi 3). Máy dừng ghi vị trí **8 giây** sau khi quản lý chia đơn cho người khác, hiện dòng báo |
| 10. Cơ sở dữ liệu | Đạt. 39/39 điểm vị trí nằm trong khoảng các lượt chạy (SC-005); đặt một điểm cũ 31 ngày, khởi động lại backend: điểm đó bị xóa, ảnh còn giữ |
| 11. `make check` | Đạt cả 6 phần (sau khi sửa lỗi) |

SC-006: trang quản lý thấy "Đang tới" **0,8 giây** sau khi bấm Xuất phát; "Đã tới" có ngay khi có mạng (bước 4).

## Lỗi tìm thấy khi chạy thật (đã sửa, commit `fb1eb17`)

| # | Lỗi | Sửa |
|---|---|---|
| 1 | Lượt chạy bình thường bị gắn "GPS gián đoạn": máy chỉ ghi điểm khi đi được 10 m, nên đứng yên quá 2 phút (chờ xuất phát, chờ đèn) bị coi là mất GPS | Chỉ gắn khi khoảng trống trên 2 phút **và** vị trí dời xa hơn 200 m. Thêm test đứng yên 3 phút |
| 2 | Mở app là bị đẩy sang trang Cài đặt "Báo thức và lời nhắc", không giải thích | Bỏ việc tự mở. Máy đã cho báo thức chính xác thì nhắc đúng phút; chưa cho thì Android nhắc gần đúng. Kiểm lại trên máy ảo: đặt quyền về "deny", mở app không còn nhảy sang Cài đặt |
| 3 | Đơn đang chạy bị quản lý lấy lại: app dừng ghi và đơn biến mất nhưng không báo gì cho nhân viên | Hiện dòng báo "Đơn … đã bị quản lý lấy lại hoặc hủy; app đã dừng ghi quãng đường" tới khi đăng xuất. Thêm test controller và test màn hình |
| 4 | Quản lý sửa km 2,5 → 2,8 nhưng app nhân viên vẫn hiện 2,5 | Khi tải đơn, lượt đã tới đã gửi xong lấy km trên máy chủ; lượt nhân viên vừa sửa mà chưa gửi thì giữ số trên máy. Thêm test |

## Điểm cần chủ dự án biết (chưa sửa)

1. **Nút "Mở vị trí chụp" lần đầu không mở tab**, console báo lỗi không rõ (bản release nén tên). Thử lại 4 lần sau đó (cả bản profile và release) đều mở đúng; chưa tái hiện được nên chưa sửa.
2. **App mở lên mặc định ngày mai** ở mục Đơn lên tuyến (đúng quyết định Phase 4: chuẩn bị tuyến hôm sau). Trong ngày chạy đơn, nhân viên phải bấm ô ngày để chọn hôm nay. Nếu anh muốn từ Phase 5 mặc định "hôm nay khi còn đơn chưa tới" thì cần sửa spec.
3. **Lịch chọn ngày hiện tiếng Anh** khi điện thoại để tiếng Anh (máy ảo); có từ Phase 4.
4. **Nhắc trễ khi chưa cấp báo thức chính xác**: Android có thể nhắc trễ vài phút. Android 14 trở lên mặc định không cấp quyền này cho app mới cài. SC-003 (lệch ≤ 1 phút) đo trên máy ảo khi đã có quyền; trên máy thật cần xem lại ở T043.

## Test tự động (`make check` đạt cả 6 phần)

| Phần | Kết quả |
|---|---|
| Backend (Jest e2e trên PostgreSQL thật) | 48 bộ, 363 test: schema lượt chạy, xuất phát, điểm, tới nơi kèm ảnh, hủy, gửi lại không trùng, chia lại hoặc hủy đơn đang chạy, sửa km, cảnh báo trễ, ảnh, xóa dữ liệu hết hạn, bảng quyền cho 7 route mới |
| App nhân viên | 126 test: hàng chờ, tính km GPS (gồm đứng yên lâu), bộ điều khiển chạy đơn (gồm báo đơn bị lấy lại, km quản lý sửa), nút trên thẻ, nhắc trễ, màn 320 điểm chữ 1,5 lần |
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
9. Quy tắc "GPS gián đoạn" thêm điều kiện dời xa hơn 200 m; không tự xin báo thức chính xác (research R2, R6 đã cập nhật).

## Chờ chạy thật (T043)

- Bước 12: cài APK lên máy Android thật của chủ dự án, chạy một chặng thật 2–10 km, so km với Google Maps (SC-002, lệch ≤ 10%).
- Trên máy thật: xem nhắc trễ có đúng giờ không khi chưa cấp báo thức chính xác, và sau khi khởi động lại máy.
- Tài khoản thử `0399690088` có ba đơn DH000036–038 ngày 10/11 (dữ liệu giả).
