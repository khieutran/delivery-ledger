# Research: Gói, bảng giá và nhận đơn

## Đọc file Excel ở đâu

- **Decision**: Trang quản lý giải mã `.xlsx` bằng `excel`, tách trường bằng quy tắc trong core, gửi JSON lên backend. Backend kiểm tra lại mọi trường.
- **Rationale**: FR-012 yêu cầu một quy tắc đọc chung với app nhân viên, quy tắc đó đang viết bằng Dart. Đọc ở server phải viết lại bằng TypeScript và giữ hai bản khớp nhau.
- **Alternatives**: Đọc ở backend bằng thư viện Node. Bỏ vì lặp quy tắc.

## Xem trước và trùng đơn

- **Decision**: Hai bước. `POST /orders/import/check` trả các dòng trùng với đơn đã có. `POST /orders/import` lưu các dòng được chọn trong một giao dịch.
- **Rationale**: Quản lý thấy lỗi và trùng trước khi lưu; lưu một lần, lỗi thì không lưu dòng nào.
- **Trùng** là cùng số điện thoại chính và cùng ngày, bỏ qua đơn đã hủy.

## Quận/huyện

- **Decision**: 22 quận/huyện cũ của TP.HCM cộng "Khác" và "Chưa rõ". "Quận 2", "Quận 9" được nhận là "Thủ Đức". Chuẩn hóa bỏ dấu, bỏ chữ "quận", "q.", "huyện", "h.". Tên không nhận ra luôn ra "Chưa rõ"; "Khác" chỉ do quản lý chọn tay.
- **Rationale**: Chủ dự án chọn quận cũ.

## Giờ "2h chiều"

- **Decision**: "chiều", "tối", "pm" cộng 12 giờ khi giờ nhỏ hơn 12; "sáng", "am" giữ nguyên; giờ không đọc được thì để trống và đánh dấu.
- **Rationale**: Lỗi đã ghi trong plan tổng. Không tự đoán để tránh giao sai giờ.

## Mã đơn

- **Decision**: Số tăng dần do cơ sở dữ liệu cấp, hiển thị dạng `DH000123`.
- **Rationale**: Ngắn, đọc qua điện thoại được, không trùng.

## Lưu giá lúc tạo

- **Decision**: Đơn lưu `packageName`, `priceVnd`, `templateName` và bảng hàng hóa riêng. Gói và mẫu chỉ được tham chiếu, đổi về sau không ảnh hưởng.

## Trạng thái đơn trong Phase 2

- **Decision**: `NEW` và `CANCELLED`. Phase 3 thêm trạng thái sau khi chia.
