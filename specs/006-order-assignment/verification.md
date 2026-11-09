# Kiểm chứng Phase 3: Chia đơn và nhân viên nhận đơn

Ngày chạy thật: 2026-11-09. Trang quản lý trên Chrome (1680×1000), app nhân viên trên máy ảo Android `Pixel_6` (ảnh `google_apis`, Android 14) khởi động lạnh, backend trong Docker với khóa Firebase thật của dự án `so-giao-hang-dev`.

## Test tự động

| Phần | Kết quả |
|---|---|
| Backend (Jest e2e trên PostgreSQL thật) | 39 bộ, 280 test xanh, gồm bảng quyền cho 9 route mới |
| Trang quản lý (`flutter test`) | 100 test xanh |
| App nhân viên (`flutter test`) | 46 test xanh |
| `make check` | Đạt cả 6 phần |

## Chạy theo `quickstart.md`

| Bước | Kết quả | Ảnh |
|---|---|---|
| 1. Lọc Thủ Đức, chọn 5 đơn, chia cho `0900000002` | Hộp chọn chỉ có nhân viên đang hoạt động, cảnh báo đơn có ngày đã qua; 5 đơn hiện "Nhân Viên Mẫu", dấu "Chia" | `screens/web-da-chia.png` |
| 2. Thông báo khi chia | Thông báo thật "Có 5 đơn mới · Ngày 08/11: Thủ Đức" tới máy sau **3,2 giây** (SC-002 ≤ 10 giây). Bấm vào mở đúng ngày | `screens/app-thong-bao.png` |
| 3. Xem đơn | Đủ khách, số điện thoại, địa chỉ, ngày dương và âm, giờ, gói, mẫu, hàng hóa, cọc, ghi chú; không có giá bán | `screens/app-chi-tiet-don.png` |
| 4. Gọi khách, ghi kết quả | Mở trình gọi đúng số; ghi Chưa gọi được kèm ghi chú: máy chủ lưu `CONTACT_FAILED`, số lần chưa gọi được = 1 | |
| 5. Mất mạng | Tắt wifi và dữ liệu, ghi Đã gọi được: app báo "Đã lưu trên máy, chưa đồng bộ". Bật mạng: bản ghi lên máy chủ đúng một lần sau ~18 giây, đơn sang Đã liên hệ | |
| 6. Chia lại, hủy, đổi giờ, đổi địa chỉ | Ba loại thông báo tới máy (`SENT`); đơn chuyển và đơn hủy biến khỏi app; bấm thông báo đổi thông tin mở thẳng chi tiết đơn với giờ, địa chỉ mới. Người nhận chưa đăng nhập máy nào ghi `FAILED · NO_DEVICE` | |
| 7. Lịch sử trên trang quản lý | Đủ chia, đổi thông tin, từ chối kèm lý do, mới nhất trước | `screens/web-lich-su.png` |
| 8. Đăng xuất | Máy bị xóa khỏi `devices` (1 → 0); chia đơn sau đó ghi `FAILED · NO_DEVICE`, máy không nhận thông báo. Đăng nhập lại thì máy đăng ký lại | |
| 9a. Từ chối đơn | Từ mục Chờ liên hệ, bấm Từ chối, gõ lý do, Trả đơn: đơn biến khỏi app; máy chủ đơn về Mới, bỏ người giữ, ghi người trả và lý do; trang quản lý lọc "Bị trả về" ra đúng đơn, cột Nhân viên ghi đỏ "Bị trả về · người trả: lý do"; chia lại thì dấu mất | `screens/app-tu-choi.png`, `screens/app-da-tra-don.png`, `screens/web-bi-tra-ve.png` |
| 9. Bộ gửi giả | Kiểm bằng test e2e (`PUSH_DRIVER=fake` ghi `FAKE`); không chạy tay vì máy đang dùng khóa thật | |
| 10. `make check` | Đạt | |

## Đối chiếu với thiết kế đã duyệt (`specs/004-courier-screens/screens/`)

Giữ đúng: đầu trang xanh "SỔ GIAO HÀNG" có nút ngày và ba ô đếm; thẻ đơn to màu theo trạng thái với nhãn viền tròn, dòng địa chỉ và giờ có mặt; chi tiết đơn có đầu trang tên khách viết serif, khối "Thông tin đơn" có biểu tượng và số điện thoại bấm Gọi, ghi chú nền đỏ nhạt, nút lớn ở đáy; tab "Giao Hàng" biểu tượng xe máy; màn Khác.

Khác có chủ đích:
- Ba ô đếm đổi thành Đã chia / Đã liên hệ / Chưa gọi được; thêm hai mục Chờ liên hệ và Theo ngày (FR-023), thẻ ở mục Chờ liên hệ có dòng ngày và hai nút Từ chối, Gọi.
- Tab **Thu Nhập** không còn trên thanh tab; chủ dự án xác nhận ngày 2026-11-09 để ẩn tới Phase 6, khi có bước hoàn thành đơn và tiền do máy chủ tính.
- Tạm ẩn theo FR-018: Thêm đơn, Bắt đầu/Kết thúc ca, tab Thu Nhập, giá bán, ô ảnh Trước/Giữa/Sau, Hoàn thành đơn, nút sửa đơn. Quay lại ở Phase 5–6 trên dữ liệu máy chủ.
- Biểu tượng thông báo là xe máy một màu trên nền lam.

## Ghi chú

- Bấm vào nhóm nhiều thông báo gộp thì Android mở app ở danh sách, không vào một đơn; bấm một thông báo đơn lẻ thì mở đúng màn.
- Màn Hồ sơ của app nhân viên có từ trước Phase 3 và chưa theo bộ thiết kế; để làm ở đợt chỉnh giao diện sau.
- iOS chưa kiểm chứng vì chưa có máy Mac có Xcode.
- Dữ liệu giả đã bị đổi khi chạy thử: DH000013 đã hủy, DH000017 chuyển cho "Nhân Viên Mới", DH000028 đổi giờ, địa chỉ và bị trả về rồi chia lại, DH000005 có hai lần liên hệ.
