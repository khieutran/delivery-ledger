# Data Model: Phase 5

Migration: `backend/prisma/migrations/<timestamp>_delivery_run/`.

## Thay đổi enum

- `order_status` thêm `ON_THE_WAY` (Đang tới), `ARRIVED` (Đã tới).
- `order_event_type` thêm `RUN_STARTED`, `RUN_CANCELLED`, `ARRIVED`, `KM_EDITED`.

## `company_settings`

| Cột mới | Kiểu | Ghi chú |
|---|---|---|
| `late_minutes` | int, mặc định 30 | CHECK 10–120 |

## `runs` (lượt chạy đơn)

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `id` | uuid | App sinh khi Xuất phát, dùng để gửi lại không trùng |
| `order_id` | uuid FK `orders.id` | |
| `courier_id` | uuid FK `users.id` | |
| `started_at` | timestamptz | Giờ trên máy lúc bấm Xuất phát |
| `arrived_at` | timestamptz null | |
| `cancelled_at` | timestamptz null | |
| `cancel_reason` | enum `run_cancel_reason` null | `COURIER` (Hủy xuất phát), `REASSIGNED`, `UNASSIGNED`, `ORDER_CANCELLED` |
| `gps_meters` | int null | Quãng đường GPS; null khi không có GPS |
| `edited_meters` | int null | Số đã sửa; null khi chưa sửa |
| `edited_by_id` | uuid null FK `users.id` | |
| `edit_reason` | text | Bắt buộc khi quản lý sửa |
| `gps_state` | enum `run_gps_state` | `OK`, `GAP`, `NONE` |

Ràng buộc:

- Một lượt đang mở mỗi nhân viên: chỉ mục duy nhất một phần trên `courier_id` với `arrived_at IS NULL AND cancelled_at IS NULL`.
- Một lượt đang mở hoặc đã tới mỗi đơn: chỉ mục duy nhất một phần trên `order_id` với `cancelled_at IS NULL`.
- CHECK không vừa tới vừa hủy; `gps_meters`, `edited_meters` ≥ 0 và ≤ 500000.

Km dùng về sau = `edited_meters` nếu có, không thì `gps_meters`.

## `run_points`

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `run_id` | uuid FK `runs.id` (xóa theo) | |
| `seq` | int | Tăng dần trong một lượt; khóa chính `(run_id, seq)` |
| `lat`, `lng` | double precision | CHECK trong khoảng hợp lệ |
| `accuracy` | real | Mét |
| `recorded_at` | timestamptz | Chỉ mục để xóa sau 30 ngày |

## `run_photos`

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `run_id` | uuid PK, FK `runs.id` | Một ảnh mỗi lượt ở Phase 5 |
| `file_name` | text | Tên file trong `UPLOAD_DIR`, máy chủ đặt (UUID), không lấy từ app |
| `taken_at` | timestamptz | |
| `lat`, `lng`, `accuracy` | null được | Null khi không đọc được vị trí lúc chụp |
| `size_bytes` | int | ≤ 1,5 MB sau giải mã |
| `created_at` | timestamptz | Chỉ mục để xóa sau 12 tháng |

## Chuyển trạng thái đơn

```text
ASSIGNED ──Đã liên hệ──▶ CONTACTED ──Xuất phát──▶ ON_THE_WAY ──Tới nơi──▶ ARRIVED
                              ▲                        │
                              └──── Hủy xuất phát ─────┘
ON_THE_WAY ── chia lại / bỏ chia / hủy (quản lý) ──▶ lượt chạy đóng với cancel_reason tương ứng
ARRIVED: không chia lại, không bỏ chia (đơn vào `skipped` với lý do `ARRIVED`); quản lý vẫn hủy được
```

Tuyến (Phase 4) gồm `CONTACTED`, `ON_THE_WAY`, `ARRIVED`; đơn nhân viên đang giữ gồm thêm `ASSIGNED`.

## Trạng thái trễ (tính khi đọc, không lưu)

- Đơn có giờ hẹn `T` (giờ Việt Nam), chưa `ARRIVED`: `SOON` khi `T − late_minutes ≤ bây giờ < T`; `LATE` khi `bây giờ ≥ T`.
- Đơn `ARRIVED` sau `T`: `arrivedLateMinutes = phút(arrived_at − T)`.
- Đơn không có giờ hẹn: không tính.
