# API Contract: Phase 8 (014-work-schedule)

Định dạng lỗi chung `{ code, message, ...extra }`. Ngày dạng `YYYY-MM-DD`, giờ ISO-8601 UTC.

## Nhân viên (COURIER)

### `GET /me/schedule?week=YYYY-MM-DD`

`week` là thứ Hai của tuần; bỏ trống = tuần kế tiếp. Chỉ tuần này hoặc tuần kế tiếp, khác thì 400 `WEEK_OUT_OF_RANGE`.

```json
{
  "weekStart": "2026-11-16",
  "submittedAt": "2026-11-14T13:30:00.000Z",
  "version": "2026-11-14T13:30:00.000Z",
  "serverTime": "2026-11-15T02:00:00.000Z",
  "days": [
    { "date": "2026-11-16", "morning": true, "afternoon": true, "note": "",
      "lockedAt": "2026-11-15T05:00:00.000Z", "locked": false,
      "orders": { "morning": [], "afternoon": [] } },
    { "date": "2026-11-18", "morning": false, "afternoon": true, "note": "",
      "lockedAt": "2026-11-17T05:00:00.000Z", "locked": false,
      "orders": { "morning": [], "afternoon": ["DH000160"] } }
  ]
}
```

- Luôn đủ 7 ngày. `submittedAt = null` là chưa đăng ký.
- `version`: thời điểm thay đổi gần nhất của lịch tuần đó (bất kỳ ai sửa); `null` khi chưa có gì.
- `orders` là mã đơn đang giữ của nhân viên trong ca đó (đơn không giờ nằm ở cả hai ca).

### `PUT /me/schedule`

```json
{ "weekStart": "2026-11-16", "baseVersion": "2026-11-14T13:30:00.000Z",
  "days": [ { "date": "2026-11-16", "morning": true, "afternoon": false, "note": "Chiều đi khám" } ] }
```

- Gửi đủ 7 ngày kèm `baseVersion` lấy từ lần `GET` trước. Máy chủ chỉ ghi những ngày khác giá trị hiện có. Trả lại đúng dạng `GET`.
- Lỗi:
  - 409 `SCHEDULE_STALE`: `baseVersion` khác `version` hiện tại (quản lý hoặc máy khác vừa sửa); không ghi gì, app tải lại và báo "Quản lý vừa sửa lịch, xem lại rồi gửi".
  - 409 `DAY_LOCKED` `{ dates: [...] }`: đổi ngày đã khóa (gửi đúng giá trị cũ của ngày khóa thì không lỗi).
  - 409 `SHIFT_HAS_ORDERS` `{ shifts: [{ date, shift, orders: ["DH000160"] }] }`.
  - 400 `VALIDATION_ERROR`: thiếu ngày, ngày ngoài tuần, ghi chú quá 200 ký tự.
- Đặt `work_weeks.submitted_at`; ghi `work_day_changes` cho ngày đổi; không gửi thông báo.

## Quản lý (ADMIN)

### `GET /schedules?week=YYYY-MM-DD`

```json
{
  "weekStart": "2026-11-16",
  "couriers": [
    { "id": "uuid", "fullName": "Nhân Viên Mẫu An", "phone": "0900000022",
      "submittedAt": "…" ,
      "days": [ { "date": "2026-11-16", "morning": true, "afternoon": true, "note": "",
                  "orders": { "morning": [], "afternoon": [] } } ] }
  ],
  "totals": [ { "date": "2026-11-16", "morning": 3, "afternoon": 3 } ]
}
```

- Nhân viên đang hoạt động, xếp theo tên. Người chưa đăng ký có `submittedAt = null` và 7 ngày không ca.

### `PUT /schedules/:userId/days/:date`

`{ "morning": true, "afternoon": false, "note": "" }` → trả `GET /schedules` của tuần chứa ngày đó.
- Không bị khóa theo giờ. 409 `SHIFT_HAS_ORDERS` như trên. 404 khi không phải nhân viên.
- Chưa có `work_weeks` thì tạo (người gửi là quản lý).
- Xếp thông báo `SCHEDULE_CHANGED` cho nhân viên nếu ngày đó đổi.

### `POST /schedules/:userId/fill`

`{ "weekStart": "2026-11-16" }`: bật cả hai ca 7 ngày, giữ ghi chú. Một thông báo `SCHEDULE_CHANGED`.

## Chia đơn (sửa)

### `GET /orders/assignees?dates=…&orderIds=a,b`

Mỗi nhân viên thêm:

```json
"schedule": { "state": "OK", "missing": [] }
```

- `state`: `OK`, `MISSING` (thiếu ca, `missing: [{ "date": "2026-11-16", "shift": "AFTERNOON" }]`), `UNREGISTERED` (chưa gửi lịch tuần có đơn đang chọn).
- `shift`: `MORNING`, `AFTERNOON`, `DAY` (đơn không giờ).
- Không truyền `orderIds` thì `schedule = null` (giữ tương thích).

### `POST /orders/assign`

Thêm lỗi 409 `SCHEDULE_CONFLICT`:

```json
{ "code": "SCHEDULE_CONFLICT", "message": "Nhân viên không đăng ký ca của 1 đơn",
  "conflicts": [ { "orderId": "uuid", "code": "DH000153", "date": "2026-11-16", "shift": "AFTERNOON" } ] }
```

Không chia đơn nào khi có xung đột.

### `PATCH /orders/:id`

Đơn đang giữ đổi ngày hoặc giờ có mặt sang ca người giữ không đăng ký: 409 `SCHEDULE_CONFLICT` (cùng dạng).

## Thông báo đẩy

| Loại | Tiêu đề | Nội dung | `data.route` |
|---|---|---|---|
| `SCHEDULE_REMINDER` | "Đăng ký lịch tuần sau" | "Tuần 16/11–22/11, đăng ký trước 12:00 hôm nay" | `schedule?week=2026-11-16` |
| `SCHEDULE_CHANGED` | "Lịch làm việc đã được điều chỉnh" | "Quản lý sửa lịch ngày 18/11" (điền nhanh: "Quản lý điền lịch tuần 16/11–22/11") | `schedule?week=2026-11-16` |

## Bảng phân quyền thêm

| Route | ADMIN | COURIER | Chưa đăng nhập |
|---|---|---|---|
| `GET/PUT /me/schedule` | 403 | ✓ | 401 |
| `GET /schedules`, `PUT /schedules/:userId/days/:date`, `POST /schedules/:userId/fill` | ✓ | 403 | 401 |
