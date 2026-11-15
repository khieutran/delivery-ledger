# Data Model: Phase 9 (013-company-info)

Hai migration Prisma: `013_company_info` (thêm bảng, cột, enum) và `013_drop_template_items` (xóa `template_items`, ở US1). Tiền vẫn là số nguyên VND, thời gian lưu UTC (`timestamptz`).

## Bảng mới

### `package_items` — hàng chuẩn của gói

| Cột | Kiểu | Ràng buộc |
|---|---|---|
| `id` | uuid | khóa chính |
| `package_id` | uuid | → `packages.id`, xóa gói thì xóa theo |
| `position` | int | thứ tự hiển thị, 0.. |
| `name` | text | 1–80 ký tự sau khi bỏ khoảng trắng thừa |
| `unit` | text | 1–20 ký tự |
| `quantity` | int | 1–999 |
| `note` | text | mặc định `''`, tối đa 200 ký tự |

Chỉ mục `(package_id)`. Tối đa 40 dòng mỗi gói (kiểm ở máy chủ). Cùng giới hạn chữ với `order_items` hiện có.

### `template_photos` — ảnh mẫu bày trí

| Cột | Kiểu | Ràng buộc |
|---|---|---|
| `id` | uuid | khóa chính, cũng là id trong URL ảnh |
| `template_id` | uuid | → `ceremony_templates.id`, xóa theo |
| `position` | int | thứ tự |
| `file_name` | text | do máy chủ đặt (`<uuid>.jpg` / `.png`) trong `UPLOAD_DIR` |
| `content_type` | text | `image/jpeg` hoặc `image/png` |
| `size_bytes` | int | ≤ 3 145 728 |
| `created_at` | timestamptz | |

Tối đa 6 ảnh mỗi mẫu (kiểm trong transaction, khóa dòng mẫu để hai lần tải cùng lúc không vượt 6).

### `announcements` — thông báo công ty

| Cột | Kiểu | Ràng buộc |
|---|---|---|
| `id` | uuid | khóa chính |
| `title` | text | 1–120 ký tự |
| `body` | text | 1–2 000 ký tự |
| `created_by_id` | uuid | → `users.id` (quản lý đăng) |
| `created_at` | timestamptz | |
| `edited_at` | timestamptz, có thể rỗng | lần sửa gần nhất |
| `removed_at` | timestamptz, có thể rỗng | đã gỡ khi khác rỗng |

Chỉ mục `(removed_at, created_at desc)`.

### `announcement_reads` — nhân viên đã đọc

| Cột | Kiểu | Ràng buộc |
|---|---|---|
| `announcement_id` | uuid | → `announcements.id`, xóa theo |
| `user_id` | uuid | → `users.id`, xóa theo |
| `read_at` | timestamptz | lần đầu đọc |

Khóa chính `(announcement_id, user_id)`: đánh dấu đọc lần hai không tạo dòng mới.

## Bảng sửa

| Bảng | Thay đổi |
|---|---|
| `ceremony_templates` | thêm `steps text[] default '{}'` (cho phép null như các cột mảng Prisma khác, code coi null là rỗng; ≤ 20 phần tử, mỗi phần tử 1–300 ký tự) |
| `template_items` | **xóa bảng** (hàng hóa chuyển sang gói, R1) bằng migration thứ hai `013_drop_template_items`, làm ở US1 cùng lúc sửa seed và test cũ. Đơn đã tạo không bị ảnh hưởng vì hàng của đơn nằm ở `order_items` |
| `orders` | thêm `standard_items jsonb null`: bản chụp gói lúc tạo đơn hoặc lúc đổi gói, dạng `{ packageName, priceVnd, items: [{ name, unit, quantity, note }] }` (món theo thứ tự chuẩn; tên và giá là của gói lúc chụp, không phải giá quản lý sửa trên đơn). `null` = không so sánh (đơn cũ hoặc không có gói) |
| `company_settings` | thêm `phone text not null default ''` (rỗng hoặc `^0\d{9}$`) |
| enum `notification_kind` | thêm `ANNOUNCEMENT` |

## Quy tắc

- **Chụp hàng chuẩn**: máy chủ đọc `package_items` của `packageId` trong cùng transaction tạo đơn (nhập tay, dán tin nhắn, nhập Excel đều đi qua `order-writer`). `PATCH /orders/:id` đổi `packageId` thì chụp lại; đổi về rỗng thì `standard_items = null`. Sửa `package_items` không chạm đơn đã có.
- **So sánh hàng** (`orders/item-diff.ts`, hàm thuần):
  - Khóa khớp = tên chuẩn hóa (NFC, chữ thường, bỏ khoảng trắng thừa).
  - `ADDED`: có trong đơn, không có trong chuẩn.
  - `CHANGED`: cùng khóa, khác `quantity` hoặc `unit`; trả kèm `fromQuantity`, `fromUnit`.
  - Bớt: có trong chuẩn, không có trong đơn; trả trong `removedItems`.
  - Trùng tên trong cùng một danh sách: khớp lần lượt theo thứ tự xuất hiện.
- **Thông báo còn hiệu lực**: `removed_at is null`. Chưa đọc với người dùng U = còn hiệu lực và không có dòng `announcement_reads(·, U)`.
- **Gửi thông báo đẩy khi đăng**: một dòng `notifications` (loại `ANNOUNCEMENT`) cho mỗi người dùng vai trò COURIER đang hoạt động, trong cùng transaction với dòng `announcements`.

## Bản lưu trên app nhân viên (Hive)

Box `catalog_cache`:

| Khóa | Giá trị |
|---|---|
| `catalog` | `{ json, fetchedAt }` của `GET /me/catalog` |
| `template:<id>` | `{ json, fetchedAt }` của `GET /me/templates/:id` (mẫu đã ngưng mở từ đơn) |
| `photo:<id>` | `Uint8List` ảnh mẫu đã xem |

Box `announcements_cache`:

| Khóa | Giá trị |
|---|---|
| `list` | `{ json, fetchedAt }` của `GET /me/announcements` |
| `readQueue` | danh sách id thông báo đã mở khi mất mạng, chờ gửi |

Đăng xuất thì xóa cả hai box.
