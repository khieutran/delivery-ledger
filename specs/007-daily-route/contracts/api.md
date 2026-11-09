# API Contract: Phase 4

## Cài đặt (`@Roles('ADMIN')`)

| Method | Path | Body | Trả về |
|---|---|---|---|
| GET | `/settings` | | `{ name, address, nearMinutes, updatedAt, updatedBy: { id, fullName } \| null }` |
| PUT | `/settings` | `{ name (≤120), address (3–300), nearMinutes (15–240) }` | 200 như GET; 400 `VALIDATION_ERROR` |

## Tuyến

| Method | Path | Quyền | Body hoặc query | Trả về |
|---|---|---|---|---|
| GET | `/me/route` | COURIER | `day` (`YYYY-MM-DD`, bắt buộc) | Route |
| POST | `/me/route/confirm` | COURIER | `{ day, orderIds: uuid[] }` | 200 Route; 409 `ROUTE_STALE` khi `orderIds` không đúng bằng tập đơn đang giữ trong ngày (app tải lại tuyến) |
| GET | `/routes` | ADMIN | `courierId`, `day` | Route của nhân viên đó; 400 nếu `courierId` không phải nhân viên |

Route:

```json
{
  "day": "2026-11-12",
  "company": { "name": "…", "address": "…" },
  "nearMinutes": 60,
  "status": "UNCONFIRMED | CONFIRMED | NEEDS_RECONFIRM",
  "confirmedAt": "ISO | null",
  "reasons": ["Có 1 đơn mới"],
  "stops": [CourierOrder]
}
```

`stops` theo thứ tự tuyến, chỉ gồm đơn `CONTACTED` (điều chỉnh 2026-11-09), cùng dạng CourierOrder của Phase 3 (không có giá bán). Cảnh báo không trả từ máy chủ: hai ứng dụng tự tính bằng `routeLegs` trong `packages/core`.

## Chỉ đường (trên app, không qua máy chủ)

- Một chặng: `https://www.google.com/maps/dir/?api=1&origin=<A>&destination=<B>&travelmode=two-wheeler`; thiếu địa chỉ công ty thì bỏ `origin` (Maps dùng vị trí hiện tại).
- Cả tuyến: như trên kèm `waypoints=<p1>|<p2>|…`, tối đa 8 điểm dừng mỗi phần.
- Mọi giá trị mã hóa URL; địa chỉ đơn là `<địa chỉ>, <quận/huyện>, TP. Hồ Chí Minh`.
