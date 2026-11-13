# API: Thu nhập của nhân viên (Phase 012)

Chỉ vai trò COURIER, dữ liệu của chính người đăng nhập. Quản lý gọi → 403; chưa đăng nhập → 401. Tiền là số nguyên VND do máy chủ cộng. Ngày giờ theo giờ Việt Nam.

## `GET /me/income/day?day=YYYY-MM-DD`

400 khi thiếu hoặc sai dạng `day`, hoặc ngày sau hôm nay.

```json
{
  "day": "2026-11-13",
  "wageVnd": 231000,
  "pending": true,
  "orders": [
    { "id": "…", "code": "DH000140", "customerName": "chị Hồng", "completedAt": "2026-11-13T03:12:00.000Z",
      "firstOfDay": true, "orderFeeVnd": 120000, "kmFeeVnd": 0, "meters": 9500, "wageVnd": 120000, "closed": false }
  ],
  "shifts": [
    { "id": "…", "closedAt": "2026-11-13T11:45:00.000Z", "orderCount": 4, "wageVnd": 431000, "reconciled": false }
  ]
}
```

`orders` sắp theo `completedAt`; `closed` = đơn đã vào ca đã chốt. `wageVnd` gồm mọi đơn của ngày. `shifts` là ca chốt trong ngày.

## `GET /me/income/month?month=YYYY-MM`

400 khi thiếu hoặc sai dạng `month`, hoặc tháng sau tháng hiện tại.

```json
{
  "month": "2026-11",
  "wageVnd": 2099500,
  "orderFeeVnd": 2040000,
  "kmFeeVnd": 59500,
  "orderCount": 19,
  "dayCount": 7,
  "pending": { "orderCount": 2, "wageVnd": 231000 },
  "days": [ { "day": "2026-11-12", "status": "CLOSED" }, { "day": "2026-11-13", "status": "PENDING" } ],
  "shifts": [ { "id": "…", "closedAt": "2026-11-12T04:16:00.000Z", "orderCount": 2, "wageVnd": 220000, "reconciled": false } ]
}
```

Tổng chỉ gồm đơn đã vào ca đã chốt (`order_wages.shiftId` khác null) có ngày giao trong tháng. `days` chỉ có ngày có đơn. `shifts` mới nhất trước.

## Không đổi

`GET /me/shift`, `GET /me/shifts`, `POST /me/shifts` giữ như Phase 6 (specs/011 contracts/api.md).
