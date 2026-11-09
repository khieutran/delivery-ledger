# API Contract: Phase 3

Lỗi dạng `{ code, message }`. Chưa đăng nhập 401, sai vai trò 403, mật khẩu tạm 403.

## Quản lý (`@Roles('ADMIN')`)

| Method | Path | Body hoặc query | Trả về |
|---|---|---|---|
| GET | `/orders` | Thêm vào Phase 2: `status` nhận `NEW`, `ASSIGNED`, `CONTACTED`, `CANCELLED`; `assignee` là id nhân viên hoặc `none`; `returned=true` chỉ lấy đơn bị trả về | Mỗi đơn thêm `assignee: { id, fullName } \| null`, `failedContactCount`, `returned: { by: { id, fullName }, at, reason } \| null` |
| GET | `/orders/:id` | | Thêm `assignee`, `failedContactCount`, `events: OrderEvent[]` (mới nhất trước) |
| PATCH | `/orders/:id` | Như Phase 2 | Cho phép ở `NEW`, `ASSIGNED`, `CONTACTED`; `CANCELLED` trả 409 `ORDER_LOCKED` |
| GET | `/orders/assignees` | `dates` lặp được, `YYYY-MM-DD` | `[{ id, fullName, phone, orderCount }]`, chỉ nhân viên đang hoạt động; `orderCount` là số đơn `ASSIGNED`/`CONTACTED` người đó giữ trong các ngày đã cho |
| POST | `/orders/assign` | `{ orderIds: uuid[] (1..200), assigneeId }` | 200 `{ assigned: [id], unchanged: [id], skipped: [{ id, reason: 'CANCELLED' \| 'NOT_FOUND' }] }`. 400 `ASSIGNEE_INVALID` khi người nhận không phải nhân viên đang hoạt động |
| POST | `/orders/unassign` | `{ orderIds: uuid[] (1..200) }` | 200 `{ unassigned: [id], skipped: [{ id, reason: 'NOT_ASSIGNED' \| 'CANCELLED' \| 'NOT_FOUND' }] }` |

OrderEvent: `{ id, type, actor: { id, fullName }, from: { id, fullName } | null, to: { id, fullName } | null, note, phone, recordedAt }`.

## Nhân viên (`@Roles('COURIER')`)

| Method | Path | Body hoặc query | Trả về |
|---|---|---|---|
| GET | `/me/orders` | `from`, `to` (`YYYY-MM-DD`, mặc định hôm nay tới 30 ngày sau) | `{ items: CourierOrder[], serverTime }`, chỉ đơn `ASSIGNED`/`CONTACTED` mà `assignee_id` là mình |
| GET | `/me/orders/:id` | | CourierOrder; đơn không phải của mình trả 404 `ORDER_NOT_FOUND` |
| POST | `/me/orders/:id/contacts` | `{ clientId: uuid, result: 'REACHED' \| 'NOT_REACHED', phone, note? (≤500), recordedAt (ISO) }` | 201 bản ghi mới, hoặc 200 bản ghi cũ nếu `clientId` đã có. 404 nếu đơn không còn của mình, 409 `ORDER_CANCELLED` |
| POST | `/me/orders/:id/reject` | `{ reason }` (3–500 ký tự) | 200; 404 nếu đơn không còn của mình; 409 `ORDER_CANCELLED` |
| POST | `/me/devices` | `{ token, platform: 'ANDROID' \| 'IOS' }` | 204; token đã có thì chuyển sang phiên hiện tại |
| DELETE | `/me/devices/:token` | | 204, kể cả khi không có |

CourierOrder: `{ id, code, status, customerName, phones, district, address, ceremonyDate, ceremonyTime, packageName, templateName, items: [{ name, unit, quantity, note }], depositVnd, gifts, note, failedContactCount, contacts: [{ id, result, phone, note, recordedAt }] }`. Không có `priceVnd`: giá bán là số liệu của quản lý (nguyên tắc IV).

## Thông báo đẩy

| Loại | Tiêu đề | Nội dung | `data.route` |
|---|---|---|---|
| `ORDERS_ASSIGNED` | `Có N đơn mới` | `Ngày dd/mm: <quận>, <quận>` (tối đa 3 quận, thêm "…") | `orders?date=YYYY-MM-DD` (ngày sớm nhất) |
| `ORDER_UNASSIGNED` | `Đơn <mã> đã được chuyển` | `<tên khách> · dd/mm` | `orders` |
| `ORDER_CANCELLED` | `Đơn <mã> đã hủy` | `<tên khách> · dd/mm` | `orders` |
| `ORDER_CHANGED` | `Đơn <mã> đổi thông tin` | `Ngày giờ hoặc địa chỉ mới, mở để xem` | `order/<id>` |
