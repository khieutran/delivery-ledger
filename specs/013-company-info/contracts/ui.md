# UI Contract: Phase 9 (013-company-info)

Theo bản mẫu đã duyệt `mock/tra-cuu.html`. Khóa (`Key`) dùng cho test widget và kiểm chứng trên máy ảo.

## App nhân viên

### Chi tiết đơn (`assigned_order_detail_screen.dart`, sửa)

- Hai dòng lối vào, ngay dưới địa chỉ và số điện thoại khách:
  - `order-package`: "Gói · <tên> · <giá>" kèm "Hàng chuẩn ›".
    - Đơn có `itemDiff`: mở màn gói với hàng chuẩn đã chụp trong đơn (dòng phụ "Hàng chuẩn lúc tạo đơn"), kể cả gói đã ngưng.
    - Đơn cũ không có `itemDiff`: gói đang bán thì mở màn gói từ danh mục; gói đã ngưng thì không có mũi tên, không bấm được.
  - `order-template`: "Mẫu bày trí · <tên>" kèm "Xem ảnh, cách bày ›". Mở màn mẫu; mẫu đã ngưng vẫn mở được.
  - Đơn không có gói hoặc mẫu thì không có dòng tương ứng.
- Khung Hàng hóa:
  - Nhãn `items-diff-summary`. Có so sánh thì ghi "<gói> · thêm N, bớt N, đổi N" (chỉ ghi phần khác 0); khớp chuẩn thì ghi "Đúng chuẩn <gói> · N món"; `itemDiff = null` thì không có nhãn.
  - Mỗi món `order-item-<i>`. Món thêm có nhãn "thêm" (xanh lá). Món đổi có nhãn "đổi từ <số cũ>", hoặc "đổi từ <số cũ> <đơn vị cũ>" khi đổi đơn vị.
  - Món bớt nằm cuối khung, `order-item-removed-<i>`: tên và số lượng gạch ngang, nhãn "bớt" (đỏ).

### Màn mẫu bày trí (`features/catalog/presentation/screens/template_screen.dart`, mới)

- Đầu màn: tên mẫu, dòng phụ "Mẫu bày trí · N ảnh · N bước".
- Ảnh (`template-gallery`):
  - Lướt qua lại, có số "1/3" và hàng ảnh nhỏ `template-thumb-<i>`.
  - Bấm ảnh mở xem toàn màn hình, phóng to được, có nút đóng.
  - Ảnh chưa tải được khi mất mạng hiện ô "Ảnh chưa tải".
- Khung "Cách bày" (`template-steps`): các bước đánh số tròn.
- Không có ảnh và bước nào: hiện "Chưa có ảnh hay hướng dẫn cho mẫu này".
- Ghi chú cuối: "Mẫu chỉ hướng dẫn cách bày. Hàng cần mang theo xem ở khung Hàng hóa của đơn."

### Màn gói (`package_screen.dart`, mới)

- Đầu màn: tên gói, dòng phụ "<giá> · N món chuẩn".
- Khung "Hàng chuẩn" (`package-items`).
- Ghi chú: "Khách có thể đặt thêm hoặc bớt món. Hàng cần mang của từng đơn xem ở chi tiết đơn."

### Tab Khác (`more_page.dart`, sửa)

Thêm khối mới, đứng trên khối Hồ sơ:
- `more-announcements`: "Thông báo" kèm số chưa đọc `more-unread` (ẩn khi 0).
- `more-catalog`: "Gói và mẫu".
- `more-company`: "Công ty".

Nút tab Khác ở thanh đáy có số chưa đọc `tab-more-unread` (ẩn khi 0).

### Gói và mẫu (`catalog_screen.dart`, mới)

- Hai tab con `catalog-packages` "Gói (N)" và `catalog-templates` "Mẫu bày trí (N)".
- Ô tìm `catalog-search`: không phân biệt dấu và hoa thường. Không có kết quả thì ghi "Không có gói nào khớp" hoặc "Không có mẫu nào khớp".
- Mỗi gói ghi tên, "N món chuẩn" và giá.
- Mỗi mẫu có ảnh nhỏ đầu tiên và ghi "N ảnh · N bước", hoặc "Chưa có ảnh hay hướng dẫn".

### Công ty (`company_screen.dart`, mới)

- Ba dòng: tên, địa chỉ có nút `company-directions` "Chỉ đường" (mở Google Maps), số điện thoại có nút `company-call` "Gọi" (mở trình gọi `tel:`).
- Chưa có số điện thoại thì ghi "Chưa có" và nút Gọi tắt.

### Thông báo (`announcements_screen.dart`, `announcement_screen.dart`, mới)

- Danh sách mới nhất ở trên. Dòng phụ ở đầu màn ghi "N chưa đọc".
- Mỗi dòng `announcement-<id>`: tiêu đề, ngày giờ (dd/MM/yyyy · HH:mm, giờ Việt Nam), thêm "· đã sửa" nếu có, hai dòng đầu nội dung. Chưa đọc thì có chấm xanh và tiêu đề đậm.
- Màn đọc: tiêu đề chữ serif, dòng ngày (kèm "đã sửa dd/MM/yyyy" nếu có), toàn bộ nội dung.
- Bấm thông báo đẩy `announcement/<id>` thì mở thẳng màn đọc.

### Mất mạng (mọi màn mới)

- Có bản lưu: hiện bản lưu kèm dòng `info-offline` "Chưa có mạng · số liệu lúc HH:mm".
- Chưa có bản lưu: ghi "Chưa có mạng. Cần có mạng để xem lần đầu."

## Trang quản lý

- **Bảng giá và mẫu (`catalog_page.dart`):**
  - Gói: hộp sửa gói có bảng hàng chuẩn (thêm món, xóa, kéo ⋮⋮ để sắp thứ tự như bản mẫu), tối đa 40 món.
  - Mẫu: hộp sửa mẫu bỏ bảng hàng hóa, thay bằng dòng báo "Danh sách hàng hóa của mẫu đã chuyển sang hàng chuẩn của gói". Thêm khung "Ảnh mẫu (N/6)" (thêm ảnh từ máy tính, xóa, kéo để đổi thứ tự) và khung "Cách bày" (thêm, xóa, kéo để đổi thứ tự bước, đếm "N/20 bước").
- **Form đơn (`order_form_page.dart`):**
  - Chọn gói thì điền hàng chuẩn; nếu bảng hàng đã sửa thì hỏi lại "Thay hàng hóa?" trước khi thay.
  - Chọn mẫu không đổi hàng hóa.
  - Khi sửa đơn đã lưu: mỗi món có nhãn thêm, bớt, đổi theo `itemDiff`, nút "Về đúng chuẩn gói".
- **Thông báo (`features/announcements/…`, mục mới ở thanh trái):**
  - Form đăng: tiêu đề có đếm "N/120", nội dung có đếm "N/2000".
  - Danh sách đã đăng có nút Sửa và Gỡ; Gỡ phải hỏi lại trước.
- **Cài đặt (`settings_page.dart`):** ô "Số điện thoại" báo lỗi ngay dưới ô khi sai định dạng.
- **Màn hẹp:** app nhân viên ở màn 320 điểm với chữ phóng 1,5 lần không tràn; trang quản lý không tràn ở cửa sổ 1280×800.
