# Research: Làm mới các màn app nhân viên

## Thẻ đơn

- **Decision**: Giữ ý tưởng cả thẻ mang màu trạng thái như thiết kế của chủ dự án: Đã Giao xanh đậm, Đang Giao xanh vừa, Chờ Giao xanh nhạt, Đã Hủy xám. Luôn có nhãn chữ.
- **Rationale**: Đây là gu chủ dự án đã chọn, lần trước bỏ gu để dùng kiểu mặc định thì bị chê.
- **Alternatives**: Thẻ trắng có viền màu. Bỏ vì trông như giao diện mặc định.

## Màu nút cam

- **Decision**: Nút hoàn thành dùng cam đậm `#B85600`, không dùng cam sáng của thiết kế.
- **Rationale**: Chữ trắng trên cam sáng không đạt 4,5:1.

## Một đường thêm đơn

- **Decision**: Gộp `AddScreen` và hộp thoại thêm đơn thành `AddOrderPage` mở từ danh sách, có hai cách dán và nhập tay. Tab thứ ba thành Khác.
- **Rationale**: Hai đường đi đang trùng nhau. Thiết kế của chủ dự án có tab Khác.

## Sửa đơn

- **Decision**: Thêm nút Sửa ở chi tiết đơn chưa giao, giữ nhấn giữ thẻ ở danh sách.
- **Rationale**: Nhấn giữ khó phát hiện.

## Hồ sơ và kiểm tra kết nối

- **Decision**: Chuyển từ đầu màn danh sách sang tab Khác. Màn dùng chung trong core chỉ đổi qua theme của app.
- **Rationale**: Trang quản lý không được đổi.

## Test màn hình

- **Decision**: Test widget chạy với Hive thật trong thư mục tạm, giống `delivery_flow_test`.
- **Rationale**: Viewmodel tự tạo repository, không cần sửa logic để tiêm đồ giả.
