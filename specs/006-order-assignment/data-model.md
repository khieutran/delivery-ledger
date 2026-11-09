# Data Model: Phase 3

Migration: `backend/prisma/migrations/<timestamp>_order_assignment/`.

## Thay đổi ở bảng có sẵn

### `order_status` (enum)

Thêm `ASSIGNED`, `CONTACTED`. Thứ tự giá trị: `NEW`, `ASSIGNED`, `CONTACTED`, `CANCELLED`.

### `orders`

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `assignee_id` | uuid null, FK `users.id` | Người đang giữ đơn |
| `assigned_at` | timestamptz null | Lần chia gần nhất |
| `failed_contact_count` | int, mặc định 0 | Số lần Chưa gọi được kể từ lần chia gần nhất |
| `returned_by_id` | uuid null, FK `users.id` | Nhân viên vừa trả đơn; xóa khi chia lại hoặc hủy |
| `returned_at` | timestamptz null | |
| `return_reason` | text null | 3–500 ký tự |

Ràng buộc CHECK:
- `status IN ('ASSIGNED','CONTACTED')` khi và chỉ khi `assignee_id IS NOT NULL`. Đơn hủy thì `assignee_id` giữ người cuối cùng để tra cứu, nên CHECK viết là: `status = 'NEW'` thì `assignee_id IS NULL`; `status IN ('ASSIGNED','CONTACTED')` thì `assignee_id IS NOT NULL`.
- `failed_contact_count >= 0`.

Chỉ mục: `(assignee_id, ceremony_date)`.

## Bảng mới

### `order_events` (lịch sử đơn)

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `id` | uuid | |
| `order_id` | uuid FK | |
| `type` | enum `order_event_type`: `ASSIGNED`, `REASSIGNED`, `UNASSIGNED`, `REJECTED`, `CANCELLED`, `DETAILS_CHANGED`, `CONTACT_SUCCEEDED`, `CONTACT_FAILED` | |
| `actor_id` | uuid FK `users.id` | Người làm |
| `from_assignee_id` | uuid null FK | Chia lại, bỏ chia |
| `to_assignee_id` | uuid null FK | Chia, chia lại |
| `note` | text, mặc định `''` | Tối đa 500 ký tự |
| `phone` | text null | Số đã gọi, chỉ có ở hai loại liên hệ |
| `client_id` | uuid null, duy nhất | Chống trùng khi app gửi lại |
| `recorded_at` | timestamptz | Lúc xảy ra; với liên hệ là giờ trên máy nhân viên |
| `created_at` | timestamptz | Lúc máy chủ nhận |

Chỉ mục: `(order_id, recorded_at)`.

Lần liên hệ (spec Key Entities) là các dòng loại `CONTACT_*`, không tách bảng riêng.

### `devices`

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `id` | uuid | |
| `token` | text, duy nhất | Token FCM |
| `user_id` | uuid FK | |
| `session_id` | uuid FK `sessions.id`, xóa theo phiên | |
| `platform` | enum `device_platform`: `ANDROID`, `IOS` | |
| `created_at`, `updated_at` | timestamptz | |

### `notifications`

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `id` | uuid | |
| `recipient_id` | uuid FK `users.id` | |
| `kind` | enum `notification_kind`: `ORDERS_ASSIGNED`, `ORDER_UNASSIGNED`, `ORDER_CANCELLED`, `ORDER_CHANGED` | |
| `title`, `body` | text | Chữ hiện trên điện thoại |
| `data` | jsonb | `route`, `orderIds`, `date` |
| `status` | enum `notification_status`: `PENDING`, `SENT`, `FAILED`, `FAKE` | |
| `error` | text null | |
| `created_at`, `sent_at` | timestamptz | |

Một thông báo gửi tới mọi thiết bị của người nhận; `status` là kết quả chung (`SENT` khi ít nhất một máy nhận).

## Quy tắc chuyển trạng thái

| Từ | Thao tác | Tới | Lịch sử | Thông báo |
|---|---|---|---|---|
| `NEW` | Chia cho A | `ASSIGNED` | `ASSIGNED` | A: `ORDERS_ASSIGNED` (gộp theo lần chia) |
| `ASSIGNED`, `CONTACTED` của A | Chia cho B | `ASSIGNED` | `REASSIGNED` | A: `ORDER_UNASSIGNED`; B: `ORDERS_ASSIGNED` |
| `ASSIGNED`, `CONTACTED` của A | Chia cho A | không đổi | không ghi | không gửi |
| `ASSIGNED`, `CONTACTED` | Bỏ chia | `NEW` | `UNASSIGNED` | người cũ: `ORDER_UNASSIGNED` |
| `ASSIGNED`, `CONTACTED` | Hủy | `CANCELLED` | `CANCELLED` | người giữ: `ORDER_CANCELLED` |
| `NEW` | Hủy | `CANCELLED` | `CANCELLED` | không gửi |
| `ASSIGNED`, `CONTACTED` của A | A từ chối kèm lý do | `NEW`, bỏ người giữ, đặt `returned_*` | `REJECTED` (note = lý do) | không gửi |
| `ASSIGNED`, `CONTACTED` | Sửa ngày, giờ hoặc địa chỉ | không đổi | `DETAILS_CHANGED` | người giữ: `ORDER_CHANGED` |
| `ASSIGNED` | Nhân viên ghi Đã gọi được | `CONTACTED` | `CONTACT_SUCCEEDED` | không gửi |
| `CONTACTED` | Nhân viên ghi Đã gọi được | không đổi | `CONTACT_SUCCEEDED` | không gửi |
| `ASSIGNED`, `CONTACTED` | Nhân viên ghi Chưa gọi được | không đổi, `failed_contact_count + 1` | `CONTACT_FAILED` | không gửi |
| `CANCELLED` | Chia, bỏ chia, ghi liên hệ | từ chối (409 `ORDER_CANCELLED`) | | |

Chia lại đặt `failed_contact_count = 0` vì người mới chưa gọi. Chia hoặc hủy xóa `returned_*`.

CHECK: `returned_by_id` chỉ có khi `status = 'NEW'`.

## Dữ liệu trên app nhân viên (Hive, không có adapter)

| Box | Nội dung |
|---|---|
| `assigned_orders` | `{ fetchedAt, orders: [...] }` đúng dạng phản hồi `GET /me/orders` |
| `pending_contacts` | Danh sách `{ clientId, orderId, result, phone, note, recordedAt, attempts }` |

Đăng xuất xóa cả hai box.
