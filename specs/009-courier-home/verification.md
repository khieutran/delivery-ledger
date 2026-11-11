# Kiểm chứng: Màn Giao Hàng mới của app nhân viên

Trạng thái (2026-11-11): **đã kiểm bằng test tự động và chạy thật quickstart bước 1–11 trên máy ảo Android** (Pixel 6, khởi động lạnh). Còn chờ chủ dự án thử trên máy thật và hai tiêu chí cần người thử (SC-003, SC-006).

## Phần giao diện bị bỏ hoặc đổi so với bản trước

- **Tab "Đơn lên tuyến" không còn**, thay bằng tab **Đang giao** (chỉ hôm nay). Xem và sắp xếp tuyến ngày mai, các ngày sau: ô Tuyến ngày mai ở tab Chờ liên hệ → màn Xem tuyến.
- **Bỏ ô chọn ngày** trên đầu màn (giờ chỉ hiện ngày hôm nay). Ngày đã qua không xem trên app; quản lý xem trên web.
- **Bỏ nút làm mới ⟳**, thay bằng kéo xuống để làm mới.
- **Bỏ thanh đáy Xem cả tuyến · Chốt tuyến** ở tab Đang giao. Cả tuyến chuyển lên dòng ngày; Chốt tuyến chỉ còn ở tab Chờ liên hệ và màn Xem tuyến.
- **Bỏ trên thẻ giao:** dòng "Từ …", nút Lên, Xuống, tay kéo. Đổi thứ tự bằng giữ lâu rồi kéo, hoặc Đưa lên trước / Đưa xuống sau trong chi tiết đơn. Hủy xuất phát, Xem ảnh, Sửa km chuyển vào chi tiết đơn.
- Tab Thu Nhập vẫn ẩn tới Phase 6.

## Giao diện so với bản mẫu đã duyệt (`mock/dang-giao.png`)

| Màn | Kết quả | Ảnh |
|---|---|---|
| Tab Đang giao | Khớp bản mẫu: tab Đang giao bên trái, ba số Chờ giao · Đã giao · Trễ (ô Trễ nền trắng chữ đỏ), dòng ngày âm lịch và nút Cả tuyến, thẻ ba tầng, giờ có mặt chữ lớn góc phải | `screens/app-today.png` |
| Gần trễ, trễ | Khớp: dải "Gần trễ ··· Còn N phút" vàng, "Trễ giờ ··· Trễ N phút" đỏ, nền cả thẻ chớp 0,6 giây, không viền | `screens/app-today.png`, `screens/app-arrived-late.png` |
| Đang giao, Đã giao | Khớp: "● Đang giao · xuất phát HH:mm" kèm Tới nơi; đã giao nền xanh đậm, nhãn xanh lá "✓ Đã giao HH:mm · N km", không hàng nút | `screens/app-going.png`, `screens/app-arrived-late.png` |
| Chi tiết đơn | Thêm mục Chạy đơn (Hủy xuất phát) và Thứ tự giao (Đưa lên trước, Đưa xuống sau) dưới Thông tin đơn | `screens/app-detail-going.png` |
| Tab Chờ liên hệ | Khớp: ba số Chờ liên hệ · Đã liên hệ · Chưa gọi được; ô Tuyến ngày mai; thêm dòng gọn cho các ngày sau (14/11, 15/11) | `screens/app-pending-tomorrow.png`, `screens/app-pending-reconfirm.png` |
| Xem tuyến | Thẻ cùng khuôn, không nút chính; dòng chặng nền kem chỉ khi có cảnh báo; đáy có Xem cả tuyến và Chốt tuyến | `screens/app-plan-warnings.png`, `screens/app-plan-confirmed.png` |

Khác bản mẫu:
1. Bản mẫu có dòng chữ nhỏ "Kéo danh sách xuống để tải lại" ở đầu danh sách; app chưa có, vì chủ dự án nói có thể bỏ.
2. Thẻ ở tab Chờ liên hệ giữ khuôn cũ của Phase 4, đúng spec; chưa đổi sang bố cục ba tầng.

## Chạy quickstart

Máy ảo Pixel 6 (khởi động lạnh), APK debug trỏ `10.0.2.2:3000`, nhân viên `0900000002`, 11:28 ngày 11/11. Dữ liệu giả: 5 đơn hôm nay (11:38, 11:18, 13:28, 13:58, 14:28), 3 đơn ngày mai, 2 đơn chưa liên hệ.

| Bước | Kết quả |
|---|---|
| 1. Mở app | Đạt. Vào tab Đang giao hôm nay; số trên đầu 5 · 0 · 1, ô Trễ chữ đỏ |
| 2. Gần trễ, trễ | Đạt. "Còn 10 phút" (vàng), "Trễ 10 phút" (đỏ); số phút tự đổi mỗi phút (Còn 9, Trễ 11, 13, 14…) mà không cần tải lại |
| 3. Giảm chuyển động | Đạt. Chưa bật: màu nền thẻ trễ đổi qua 3 ảnh cách nhau 0,3 giây. Bật "Xóa hiệu ứng động": cả 3 ảnh cùng màu `#F7B4AE` |
| 4. Xuất phát, chi tiết, Tới nơi | Đạt. Thẻ "Đang giao · xuất phát 11:29" kèm Tới nơi; chạm thẻ mở chi tiết có Hủy xuất phát và Đưa lên/xuống; Tới nơi chụp ảnh → thẻ xanh đậm "✓ Đã giao 11:31", số trên đầu 4 · 1 · 1 |
| 5. Giữ lâu kéo | Đạt. Kéo đơn 3 lên vị trí 2: thứ tự đổi, máy chủ nhận ngay (tuyến hôm nay thành Đã chốt với thứ tự mới) |
| 6. Mất mạng đổi thứ tự | Đạt. Tắt mạng, đổi thứ tự: thẻ giữ thứ tự mới, máy chủ chưa đổi. Bật mạng: máy chủ nhận sau **8 giây** (SC-005 ≤ 10 giây) |
| 7. Kéo để làm mới | Đạt. Kéo xuống ở đầu danh sách hiện vòng tải; không còn nút ⟳, không còn thanh đáy |
| 8. Tuyến ngày mai | Đạt. Ô "4 đơn đã liên hệ · Chưa chốt"; Xem tuyến có "Sai thứ tự giờ", "Sát giờ" kèm Từ chối; giữ lâu kéo sửa thứ tự rồi Chốt tuyến: "Đã chốt lúc 11:35"; quay lại ô ghi "✓ Đã chốt 11:35"; bấm Đã liên hệ thêm một đơn ngày mai: "Cần chốt lại: Có 1 đơn mới" |
| 9. Đưa lên, xuống trong chi tiết | Đạt. "Đưa xuống sau" đưa đơn từ vị trí 2 xuống 3, máy chủ nhận ngay. Thao tác cho trình đọc màn hình kiểm bằng test (chưa bật TalkBack trên máy ảo) |
| 10. Màn 320 điểm chữ 1,5 lần | Đạt. Đổi mật độ màn hình về bề ngang 320 điểm, chữ 1,5 lần: chữ tự xuống dòng, nhật ký app không có lỗi tràn |
| 11. `make check` | Đạt cả 6 phần: backend 363, app 197, trang quản lý 117, core 113, phân tích code sạch |

## Lỗi tìm thấy trong lúc làm (đã sửa)

1. **Thẻ giao tràn 11 điểm** ở màn 320 điểm chữ 1,5 lần (dòng tên và giờ có mặt). Lỗi lộ ra khi chuyển test chạy đơn sang thẻ mới. Đã sửa: cụm giờ tự thu nhỏ trong khoảng 40% bề ngang.
2. **Test backend chạy đơn hỏng đúng ngày 11/11/2026**: test dùng mốc giờ cố định 02:00 UTC ngày 11/11, nên khi chạy sau giờ đó, lịch sử đơn bị đảo thứ tự. Lỗi nằm ở test, code không sai. Đã đổi test sang mốc giờ tính từ giờ thật.

## Điểm cần chủ dự án biết

1. **SC-003, SC-006 cần người thử:** 5 người xem màn 5 đơn có chỉ ra đúng đơn trễ, gần trễ trong 3 giây không; giữ lâu kéo có thành công ngay lần đầu không. Em không đo được trên máy ảo.
2. **Đổi thứ tự trong ngày ghi lại giờ chốt** (research R6): trang quản lý sẽ hiện "Đã chốt" với giờ của lần đổi thứ tự gần nhất.
3. **Đổi thứ tự lúc mất mạng chưa có dấu "Chưa đồng bộ"** trên thẻ. Thứ tự vẫn giữ trên máy và tự gửi khi có mạng (8 giây trên máy ảo).
4. **Nút Từ chối ở chi tiết đơn đang chạy** vẫn hiện như trước; bấm thì máy chủ trả lỗi "đơn đang chạy". Có từ Phase 5, chưa đổi.
5. Năm file vượt mức "nên dưới 300 dòng" của chuẩn cấu trúc (đều dưới mức bắt buộc 500): `delivery_card.dart` 382, `assigned_orders_controller.dart` 399, `assigned_orders_screen.dart` 424, `route_view.dart` 429, `assigned_order_detail_screen.dart` 432.

## Ghi chú TDD

- T016 (nền chớp, dải cảnh báo): test viết trước code nhưng chạy lần đầu sau khi đã có code, vì lúc đó `make check` đang chạy. Không quan sát được bước đỏ.
- T036 (không còn thanh đáy, Cả tuyến): test xanh ngay khi viết vì phần này đã làm cùng US1.
- Các task code còn lại đều thấy test đỏ trước khi viết code.

## Thay đổi so với plan

1. Research R8: `GET /me/orders` chỉ trả đơn từ hôm nay, nên đơn đang chạy từ hôm trước được tải riêng bằng `GET /me/orders/:id`.
2. Thêm `route_maps.dart` (mở Google Maps một chặng, cả tuyến) dùng chung cho tab Đang giao và màn Xem tuyến; xóa widget `RunActions`, luồng chạy đơn gom vào `RunFlows`.
3. Dòng chặng (`RouteLegRow`) có thêm kiểu chữ tối để đặt trên nền sáng ở màn Xem tuyến.

## Máy thật

- APK mới ở `~/Downloads/so-giao-hang-phase5.apk`, trỏ `192.168.1.39:3000` (IP hiện tại của Mac).
- Tài khoản thử `0399690088` có 3 đơn giả chiều 11/11 (DH000049–051, 15:00, 16:30, 18:00).
