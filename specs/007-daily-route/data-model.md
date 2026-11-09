# Data Model: Phase 4

Migration: `backend/prisma/migrations/<timestamp>_daily_route/`.

## `company_settings` (một dòng duy nhất)

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `id` | int, luôn = 1 | CHECK `id = 1` |
| `name` | text, mặc định `''` | Tên công ty, ≤ 120 ký tự |
| `address` | text, mặc định `''` | Điểm đi của chặng đầu; rỗng nghĩa là chưa nhập |
| `near_minutes` | int, mặc định 60 | CHECK 15–240 |
| `updated_by_id` | uuid null, FK `users.id` | |
| `updated_at` | timestamptz | |

Migration chèn sẵn dòng `id = 1` với giá trị mặc định.

## `routes`

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `id` | uuid | |
| `courier_id` | uuid FK `users.id` | |
| `day` | date | Ngày cúng theo giờ Việt Nam |
| `order_ids` | uuid[] | Thứ tự đã chốt |
| `confirmed_at` | timestamptz | |

Duy nhất `(courier_id, day)`. Chốt lại thì ghi đè `order_ids` và `confirmed_at`.

## Tuyến khi đọc (không lưu)

1. Lấy đơn `CONTACTED` của nhân viên trong ngày (điều chỉnh 2026-11-09: đơn `ASSIGNED` chưa thuộc tuyến). Lúc đồng ý của mỗi đơn là `recorded_at` của sự kiện `CONTACT_SUCCEEDED` sớm nhất.
2. Có dòng `routes`: giữ thứ tự `order_ids` cho các đơn còn trong tuyến; đơn mới nối vào cuối theo lúc đồng ý.
3. Không có dòng: xếp theo lúc đồng ý, sớm trước; cùng lúc thì theo số đơn.
4. Trạng thái:
   - `UNCONFIRMED`: chưa có dòng `routes`.
   - `NEEDS_RECONFIRM`: có đơn mới, có đơn rời, hoặc có `DETAILS_CHANGED` của đơn trong tuyến sau `confirmed_at`. `reasons` là danh sách chữ, ví dụ `Có 1 đơn mới`, `DH000017 không còn trong tuyến`, `DH000028 đổi giờ hoặc địa chỉ`.
   - `CONFIRMED`: còn lại.
