# Quickstart: Kiểm chứng màn Giao Hàng mới

Chuẩn bị: `make up`; cài đặt cảnh báo trễ 30 phút; nhân viên `0900000002` có 5 đơn Đã liên hệ hôm nay (1 đơn hẹn bây giờ + 10 phút, 1 đơn hẹn bây giờ − 10 phút, 3 đơn sau 2 giờ), 3 đơn Đã liên hệ ngày mai chưa chốt, 2 đơn Đã chia chưa liên hệ. Máy ảo khởi động lạnh, cài APK mới, đăng nhập `0900000002`.

1. Mở app: tab Đang giao (bên trái) được chọn, hiện ngày hôm nay; ba số trên đầu Chờ giao 5 · Đã giao 0 · Trễ 1, ô Trễ chữ đỏ. So với `mock/dang-giao.png`.
2. Thẻ đơn hẹn +10 phút chớp vàng "Gần trễ ··· Còn 10 phút"; thẻ −10 phút chớp đỏ "Trễ giờ ··· Trễ 10 phút". Đợi qua giờ hẹn của thẻ vàng: tự chuyển đỏ, số Trễ thành 2.
3. Bật Cài đặt hệ thống > Trợ năng > Bỏ hiệu ứng động: thẻ cảnh báo đứng yên màu vàng, đỏ.
4. Bấm Xuất phát đơn kế tiếp: thẻ thành Đang giao màu xanh vừa, nút Tới nơi. Bấm vào thẻ (ngoài nút): chi tiết có Hủy xuất phát. Tới nơi, chụp ảnh: thẻ thành Đã giao xanh đậm, nhãn xanh lá, không có hàng nút; số trên đầu đổi.
5. Giữ lâu một thẻ chưa giao, kéo lên trên đơn khác, thả: thứ tự đổi; trang quản lý (tuyến của nhân viên hôm nay) thấy thứ tự mới. Lướt danh sách không nhấc thẻ. Thẻ đã giao không nhấc được.
6. Tắt mạng, đổi thứ tự lần nữa: thẻ giữ thứ tự mới, có dòng bản lưu. Bật mạng: trong 10 giây dòng bản lưu biến mất, trang quản lý thấy thứ tự mới.
7. Kéo danh sách xuống từ đầu: thấy vòng tải, dữ liệu mới. Không còn nút ⟳, không còn thanh dưới đáy; Cả tuyến ở cạnh dòng ngày mở Google Maps đúng thứ tự.
8. Sang tab Chờ liên hệ: số trên đầu Chờ liên hệ 2 · Đã liên hệ · Chưa gọi được; ô "Tuyến ngày mai · 3 đơn đã liên hệ · Chưa chốt". Xem tuyến: cảnh báo Sát giờ hoặc Sai thứ tự giờ (nếu có), sắp xếp bằng giữ lâu kéo, Chốt tuyến. Quay lại: ô ghi Đã chốt. Bấm Đã liên hệ một đơn ngày mai: ô chuyển Cần chốt lại.
9. Chi tiết một đơn chưa giao: Đưa lên trước, Đưa xuống sau đổi thứ tự; bật TalkBack, thẻ đọc được các thao tác này.
10. Màn 320 điểm chữ 1,5 lần (máy ảo đổi cỡ chữ và độ phân giải): không tràn.
11. `make check` đạt.
