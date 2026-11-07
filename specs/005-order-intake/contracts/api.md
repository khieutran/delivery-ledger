# API Contract: Phase 2

Mọi route dưới đây: `@Roles('ADMIN')`. Nhân viên nhận 403, chưa đăng nhập 401, mật khẩu tạm 403. Lỗi dạng `{ code, message }`.

## Gói

| Method | Path | Body | Trả về |
|---|---|---|---|
| GET | `/packages` | | Danh sách, cả gói ngừng dùng |
| POST | `/packages` | `{ name, priceVnd }` | 201 gói mới |
| PATCH | `/packages/:id` | `{ name?, priceVnd?, isActive? }` | 200 |

## Mẫu

| Method | Path | Body | Trả về |
|---|---|---|---|
| GET | `/templates` | | Danh sách kèm hàng hóa |
| POST | `/templates` | `{ name, items: [{ name, unit, quantity, note? }] }` | 201 |
| PATCH | `/templates/:id` | `{ name?, isActive?, items? }` | 200, `items` thay toàn bộ |

## Đơn

| Method | Path | Body hoặc query | Trả về |
|---|---|---|---|
| GET | `/orders` | `district` (lặp được), `from`, `to`, `status`, `q`, `sort` (`date`, `district`, `price`), `order` (`asc`, `desc`) | `{ items, total, districtCounts }` |
| GET | `/orders/:id` | | Đơn kèm hàng hóa |
| POST | `/orders` | OrderInput | 201 |
| PATCH | `/orders/:id` | OrderInput một phần | 200; 409 `ORDER_LOCKED` nếu không còn `NEW` |
| POST | `/orders/:id/cancel` | | 200 |
| POST | `/orders/import/check` | `{ rows: [{ phone, ceremonyDate }] }` | `{ duplicates: [chỉ số dòng] }` |
| POST | `/orders/import` | `{ fileName, rowCount, rows: OrderInput[] }` | 201 `{ importId, saved }`; một dòng sai thì không lưu dòng nào, trả 400 `{ code, message: "Dòng N: ...", row }` với `row` tính từ 0 |

OrderInput: `customerName`, `phones[]`, `district`, `address`, `ceremonyDate` (`YYYY-MM-DD`), `ceremonyTime?` (`HH:mm`), `packageId?`, `packageName`, `priceVnd`, `templateId?`, `templateName?`, `depositVnd`, `gifts?`, `note?`, `staffLabel?`, `source`, `items[]`.

Giới hạn: tối đa 500 dòng mỗi lượt nhập.
