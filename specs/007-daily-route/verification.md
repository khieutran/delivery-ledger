# Kiểm chứng Phase 4: Tuyến giao trong ngày và chỉ đường từng chặng

Ngày chạy thật: 2026-11-09. Trang quản lý trên Chrome (1440×900), app nhân viên trên máy ảo Android `Pixel_6` có Google Maps, backend trong Docker. Dữ liệu là đơn giả DH000029–DH000032 ngày 15/11/2026, chia cho `0900000002`.

## Giao diện so với thiết kế đã duyệt

Không màn nào của thiết kế đã duyệt bị ẩn hay thay thế trong phase này. Tab Thu Nhập vẫn ẩn tới Phase 6 như đã thống nhất ở Phase 3.

| Màn | Đối chiếu | Khác biệt |
|---|---|---|
| App, mục Theo ngày (`specs/004-courier-screens/screens/`) | Giữ đầu trang xanh, ba ô số liệu, hai nút Chờ liên hệ/Theo ngày, tiêu đề ngày dương và âm, thẻ đơn màu theo trạng thái | Thêm: khung trạng thái tuyến, số thứ tự, dòng chặng có Chỉ đường, hàng nút Lên/Xuống/kéo dưới mỗi thẻ, thanh Xem cả tuyến · Chốt tuyến ở đáy. Ba ô số liệu vẫn đếm mọi đơn đang giữ, không riêng ngày đang xem (như Phase 3) |
| Web, mục Cài đặt | Khuôn men lam: tiêu đề serif, khung chỉ lam đôi như trang Hồ sơ, thanh bên giữ nguyên | Mục mới |
| Web, Xem tuyến của nhân viên | Hộp thoại trên trang Nhân viên, thanh bên vẫn còn phía sau | Mục mới |

## Test tự động

| Phần | Kết quả |
|---|---|
| Backend (Jest e2e trên PostgreSQL thật) | 42 bộ, 308 test xanh, gồm schema, cài đặt, tuyến, bảng quyền cho 5 route mới và CORS cho PUT |
| Package dùng chung (`routeLegs`, `legLabel`) | 8 test xanh |
| Trang quản lý | 110 test xanh |
| App nhân viên | 72 test xanh |
| `make check` | Ba lần liền trước khi chạy thật đều đạt, không treo (209 s, 228 s, 185 s phần backend); lần thứ tư sau các bản sửa dưới đây cũng đạt |

## Chạy theo `quickstart.md`

| Bước | Kết quả | Ảnh |
|---|---|---|
| 1. Cài đặt | Ngưỡng 10 và địa chỉ trống báo lỗi ngay dưới ô. Lưu "Công ty Mẫu, 1 Nguyễn Huệ, Quận 1, TP. Hồ Chí Minh, 60": báo "Đã lưu cài đặt", ghi "Quản Lý Mẫu sửa lúc 09/11/2026 12:50" (giờ VN) | `screens/web-settings-errors.png`, `screens/web-settings-saved.png` |
| 2. Chia ba đơn 9:00, 9:40, 14:00 ở Quận 3, Quận 10, Gò Vấp | Tạo và chia qua API (thao tác chia trên giao diện đã kiểm ở Phase 3) | |
| 3. Mục Theo ngày | Đánh số 1–3, chặng đầu "Từ Công ty Mẫu", chặng 2 "Từ DH000029 · cách 40 phút · Sát giờ" kèm Từ chối, trạng thái "Chưa chốt" | `screens/app-route.png` |
| 4. Chỉ đường | Đơn 1: Maps mở Nguyễn Huệ → 45 Võ Văn Tần. Đơn 2: 45 Võ Văn Tần → 200 Ba Tháng Hai (Maps hiện tên tòa nhà). Maps trên máy ảo chọn ô tô vì khu vực của máy ảo không có chế độ xe máy | `screens/app-maps_leg1.png` |
| 5. Xem cả tuyến | Maps mở Nguyễn Huệ → 2 điểm dừng → 12 Quang Trung | `screens/app-maps_whole.png` |
| 6. Đổi thứ tự, chốt | Kéo bằng tay nắm chạy trên máy (dùng `input draganddrop`; `input swipe` của adb không mở được thao tác kéo). Dùng thêm nút Xuống. Sau khi chốt mà đổi thứ tự thì hiện "Cần chốt lại · Bạn vừa đổi thứ tự"; chốt lại: "Đã chốt lúc 12:58". Trang quản lý: Một → Ba → Hai, đã chốt, đơn 3 "sớm hơn 260 phút · Sai thứ tự giờ" | `screens/app-confirmed.png`, `screens/web-staff-route.png` |
| 7. Đổi giờ và chia thêm | Đổi DH000030 sang 10:00 và chia DH000032 lúc 11:00: app "Cần chốt lại · Có 1 đơn mới · DH000030 đổi giờ hoặc địa chỉ"; DH000032 chen sau DH000030 (đơn cuối có giờ ≤ 11:00) | `screens/app-reconfirm.png` |
| 8. Từ chối từ cảnh báo | Đổi DH000032 sang 10:30, chặng "Từ DH000030 · cách 30 phút · Sát giờ". Bấm Từ chối: hộp điền sẵn "Sát giờ đơn DH000030", sửa được; Trả đơn: đơn rời tuyến, máy chủ ghi người trả và lý do | `screens/app-warnings.png`, `screens/app-reject_suggested.png` |
| 9. Mất mạng | Tắt wifi và dữ liệu: thấy tuyến lần tải trước kèm "Đang xem dữ liệu lúc 13:05 09/11"; Chốt tuyến báo "Cần có mạng để chốt tuyến" | `screens/app-offline.png` |
| 10. `make check` | Đạt | |

## Lỗi tìm thấy khi chạy thật và đã sửa

1. **Trang quản lý không lưu được Cài đặt**: CORS của backend chỉ cho GET, POST, PATCH nên trình duyệt chặn `PUT /settings`. Test e2e gọi từ Node nên không thấy. Đã thêm PUT và thêm trường hợp PUT vào `test/cors.e2e-spec.ts`.
2. **Lưu lỗi mà không báo gì**: trang Cài đặt chỉ bắt lỗi từ máy chủ, bỏ qua lỗi kết nối. Đã báo "Không kết nối được máy chủ, vui lòng thử lại" cho cả lúc tải và lúc lưu, có test.
3. **Chặng sai thứ tự ghi "cách -300 phút"**: đổi thành "sớm hơn 300 phút". Nhãn chặng chuyển vào `legLabel` trong `packages/core` để app và trang quản lý ghi giống nhau.
4. **Hộp Xem tuyến trên web đổi chiều cao theo số đơn**, làm nút Ngày trước/Ngày sau nhảy chỗ dưới con trỏ. Đã cho hộp cao cố định.

## Ghi chú

- Ở màn 320 điểm chữ 1,5 lần, thẻ đơn bị tràn khi đặt số thứ tự và cột nút hai bên (test bắt được). Đã chuyển số thứ tự lên dòng chặng và nút Lên/Xuống/kéo xuống dưới thẻ để thẻ giữ đủ chiều ngang như thiết kế đã duyệt.
- Dữ liệu giả đã đổi trong lúc chạy: thêm DH000029–DH000032 ngày 15/11; DH000032 bị trả về; công ty mẫu đã có địa chỉ.

## Điều chỉnh luồng (US5), chạy thật 2026-11-09

Chủ dự án duyệt bản mẫu HTML trước khi làm (hai điện thoại cạnh nhau; icon gọi nền trắng viền xanh lá, nút Chỉ đường có icon hình thoi).

| Bước | Kết quả | Ảnh |
|---|---|---|
| 11. Thẻ chờ | Không còn chữ "Đã chia"; icon gọi ở góc phải, Chỉ đường bên phải các dòng ngày, địa chỉ, giờ; đáy có Từ chối và Đã liên hệ; dòng "Chỉ đường từ Công ty Mẫu". Mục thứ hai tên "Đơn lên tuyến (0)" | `screens/app-v2-pending-chain.png` |
| 12. Chuỗi chỉ đường | Đã liên hệ DH000029: hai thẻ chờ còn lại cùng ngày ghi "Chỉ đường từ DH000029"; Maps ở DH000030 mở 45 Võ Văn Tần → 200 Ba Tháng Hai. Đơn ngày khác (DH000028, 14/11) lên tuyến ngày 14, không ảnh hưởng tuyến ngày 15 | `screens/app-v2-maps-from-previous.png` |
| 13. Mất mạng | Kiểm bằng test widget: Đã liên hệ khi mất mạng đưa đơn lên cuối tuyến kèm "Chưa đồng bộ", thẻ chờ kế tiếp đi từ đơn đó; Chốt tuyến tạm khóa tới khi đồng bộ | |
| 14. Chốt rồi nhận thêm | Đơn lên tuyến: 1 DH000029 (từ công ty), 2 DH000030; Chốt tuyến "Đã chốt lúc 14:03"; nhận DH000031 thì nối cuối là đơn 3, tuyến "Cần chốt lại · Có 1 đơn mới" | `screens/app-v2-route.png`, `screens/app-v2-route-appended.png` |

Ghi chú:

- Thẻ hẹp (dưới 300 điểm) hoặc chữ phóng to thì nút Chỉ đường xuống dưới các dòng thay vì đứng bên phải; test 320 điểm chữ 1,5 lần không tràn.
- Dữ liệu giả: xóa dòng tuyến ngày 15/11 chốt theo luật cũ; DH000028–DH000031 đã liên hệ.
