# API Contract: Phase 9 (013-company-info)

Lỗi theo dạng chung `{ code, message }` (tiếng Việt). Mọi route cần đăng nhập. Các ví dụ JSON dưới đây là dạng máy chủ trả thật; test `fromJson` ở app phải dùng đúng các ví dụ này (bài học Phase 011).

## Quản lý (ADMIN)

### Gói: hàng chuẩn

`GET /packages` — mỗi gói có thêm `items`:

```json
[{ "id": "uuid", "name": "Gói 1", "priceVnd": 1000000, "isActive": true, "sortOrder": 0,
   "items": [{ "name": "Trái cây", "unit": "mâm", "quantity": 1, "note": "5 loại theo mùa" }] }]
```

`POST /packages`, `PATCH /packages/:id` nhận thêm `items` (tùy chọn, thay cả danh sách; tối đa 40 món). Lỗi 400 `VALIDATION_ERROR` (mã chung của hệ thống) khi tên rỗng, số lượng ngoài 1–999, quá 40 món.

### Mẫu: ảnh và cách bày

`GET /templates`:

```json
[{ "id": "uuid", "name": "Cúng xe mới", "isActive": true,
   "steps": ["Trải khăn đỏ…", "Mâm trái cây ở giữa…"],
   "photos": [{ "id": "uuid", "contentType": "image/jpeg", "sizeBytes": 412345 }] }]
```

- `POST /templates` `{ name, steps? }`; `PATCH /templates/:id` `{ name?, isActive?, steps?, photoOrder? }`.
- `photoOrder` phải chứa đúng các id ảnh hiện có của mẫu, nếu sai thì 400.
- Gửi `items` thì 400 `ITEMS_MOVED` "Hàng hóa giờ nằm ở gói".

`POST /templates/:id/photos`:
- Thân nhị phân, `Content-Type: image/jpeg` hoặc `image/png`, tối đa 3 MB.
- Trả 201 với `{ id, contentType, sizeBytes }`.
- Lỗi:
  - 400 `PHOTO_INVALID` khi không phải JPEG/PNG, chữ ký file không khớp, hoặc file rỗng.
  - 413 `PHOTO_TOO_LARGE` khi quá 3 MB.
  - 409 `PHOTO_LIMIT` khi mẫu đã có 6 ảnh.
  - 404 khi không có mẫu.

`DELETE /templates/:id/photos/:photoId` — 204; xóa cả file.

### Đơn: hàng chuẩn và so sánh

- `POST /orders`, `POST /orders/import` không đổi đầu vào. Máy chủ tự chụp `standard_items` từ gói.
- `PATCH /orders/:id` đổi `packageId` thì máy chủ chụp lại hàng chuẩn.

Mọi response đơn có `items` (`GET /orders`, `GET /orders/:id`, response tạo và sửa) có thêm `itemDiff`:

```json
"items": [
  { "name": "Trái cây", "unit": "mâm", "quantity": 2, "note": "", "change": "CHANGED", "fromQuantity": 1, "fromUnit": "mâm" },
  { "name": "Xôi gấc", "unit": "đĩa", "quantity": 1, "note": "", "change": "ADDED" },
  { "name": "Nhang đèn", "unit": "bộ", "quantity": 1, "note": "", "change": null }
],
"itemDiff": {
  "standardPackageName": "Gói 1",
  "standardPriceVnd": 1000000,
  "standardItems": [{ "name": "Trái cây", "unit": "mâm", "quantity": 1, "note": "" },
                    { "name": "Hoa cúng", "unit": "bình", "quantity": 1, "note": "" },
                    { "name": "Nhang đèn", "unit": "bộ", "quantity": 1, "note": "" }],
  "removedItems": [{ "name": "Hoa cúng", "unit": "bình", "quantity": 1, "note": "" }],
  "added": 1, "removed": 1, "changed": 1, "matchesStandard": false
}
```

`itemDiff` là `null` khi đơn không có bản chụp hàng chuẩn. `standardPackageName`, `standardPriceVnd`, `standardItems` lấy từ bản chụp lúc tạo đơn (hoặc lúc đổi gói), nên vẫn đúng khi gói đã ngưng hoặc đã sửa; app dùng để mở màn gói từ chi tiết đơn. Danh sách `GET /orders` dùng response rút gọn và không trả `itemDiff`; client không được bắt buộc trường này.

### Thông báo

| Route | Mô tả |
|---|---|
| `GET /announcements` | danh sách còn hiệu lực, mới nhất trước: `[{ id, title, body, createdAt, editedAt }]` |
| `POST /announcements` `{ title, body }` | 201; gửi thông báo đẩy cho mọi nhân viên đang hoạt động |
| `PATCH /announcements/:id` `{ title?, body? }` | 200; đặt `editedAt`, không gửi thông báo đẩy |
| `DELETE /announcements/:id` | 204; gỡ (đặt `removed_at`). Gỡ lần hai: 404 |

Lỗi 400 `VALIDATION_ERROR` (mã chung của hệ thống) khi tiêu đề rỗng hoặc quá 120 ký tự, nội dung rỗng hoặc quá 2 000 ký tự.

### Cài đặt

`GET /settings`, `PUT /settings` có thêm `phone` (chuỗi; rỗng = chưa có). Máy chủ bỏ khoảng trắng, dấu chấm, gạch ngang trước khi kiểm tra; sai định dạng thì 400 với `field: "phone"`, thông báo "Số điện thoại cần 10 chữ số, bắt đầu bằng 0".

## Nhân viên (COURIER)

### `GET /me/catalog`

```json
{
  "packages": [{ "id": "uuid", "name": "Gói 1", "priceVnd": 1000000,
                 "items": [{ "name": "Trái cây", "unit": "mâm", "quantity": 1, "note": "5 loại theo mùa" }] }],
  "templates": [{ "id": "uuid", "name": "Cúng xe mới", "steps": ["…"], "photoIds": ["uuid", "uuid"] }],
  "company": { "name": "Công ty Mẫu", "address": "1 Đường Mẫu, Quận 1", "phone": "0900000100" }
}
```

Chỉ gói và mẫu đang dùng (`isActive`), gói theo `sortOrder`, mẫu theo tên.

### `GET /me/templates/:id`

`{ "id", "name", "steps", "photoIds", "isActive" }`, kể cả mẫu đã ngưng. 404 khi không có.

### `GET /template-photos/:id` (ADMIN, COURIER)

Trả thân ảnh với `Content-Type` đúng kiểu đã lưu và `Cache-Control: private, max-age=604800`. 404 khi không có.

### Đơn của nhân viên

`GET /me/orders` và `GET /me/orders/:id` (các route đơn của nhân viên hiện có): mỗi đơn có thêm `items[].change`, `fromQuantity`, `fromUnit` và `itemDiff` như ở phần quản lý.
Mỗi đơn có thêm `packageId` và `templateId` (null khi đơn không gắn) để app mở nhanh gói và mẫu từ chi tiết đơn.

### Thông báo

`GET /me/announcements`:

```json
{ "items": [{ "id": "uuid", "title": "Từ 20/11 nhận hàng lúc 7:00", "body": "…",
              "createdAt": "2026-11-14T08:30:00.000Z", "editedAt": null, "read": false }],
  "unreadCount": 1 }
```

`POST /me/announcements/:id/read`:
- Trả 204, gọi lặp lại vẫn 204.
- 404 khi thông báo không có hoặc đã gỡ.

### Thông báo đẩy

- Loại `ANNOUNCEMENT`.
- Tiêu đề thông báo đẩy: "Thông báo mới"; nội dung: tiêu đề của thông báo công ty (khớp FR-014).
- `data`: `{ "route": "announcement/<uuid>", "announcementId": "<uuid>" }`.

## Bảng phân quyền thêm (permission-matrix.e2e-spec.ts)

| Route | ADMIN | COURIER | Chưa đăng nhập |
|---|---|---|---|
| `POST /templates/:id/photos`, `DELETE /templates/:id/photos/:pid` | ✓ | 403 | 401 |
| `GET/POST /announcements`, `PATCH/DELETE /announcements/:id` | ✓ | 403 | 401 |
| `GET /me/catalog`, `GET /me/templates/:id`, `GET /me/announcements`, `POST /me/announcements/:id/read` | 403 | ✓ | 401 |
| `GET /template-photos/:id` | ✓ | ✓ | 401 |
