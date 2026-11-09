# API: Phase 5

Lỗi theo dạng chung `{ code, message }`. Thời điểm là ISO 8601. Km truyền bằng số nguyên mét.

## Cài đặt

`GET/PUT /settings` thêm `lateMinutes` (10–120). `PUT` thiếu `lateMinutes` thì giữ giá trị cũ.

## Nhân viên (`@Roles('COURIER')`, chỉ đơn mình đang giữ)

| Method | Path | Body | Trả về |
|---|---|---|---|
| POST | `/me/runs` | `{ id: uuid, orderId, startedAt }` | 201 Run. Gửi lại cùng `id` → 200 Run cũ. 409 `RUN_ACTIVE` khi đang có lượt khác mở; 409 `ORDER_NOT_READY` khi đơn không ở `CONTACTED`; 404 khi đơn không của mình |
| POST | `/me/runs/:id/points` | `{ points: [{ seq, lat, lng, accuracy, recordedAt }] }` (≤ 500 điểm) | 204. Điểm trùng `seq` bỏ qua. Lượt đã đóng (tới, hủy, bị lấy lại) vẫn nhận điểm để giữ đủ quãng đường đã đi khi nhân viên gửi bù sau lúc mất mạng |
| POST | `/me/runs/:id/arrive` | `{ arrivedAt, gpsMeters \| null, gpsState, editedMeters \| null, photo: { data: base64 JPEG, takenAt, lat?, lng?, accuracy? } }` | 200 Run. Gửi lại khi đã tới → 200 Run cũ. 409 `RUN_CLOSED` khi lượt đã hủy |
| POST | `/me/runs/:id/cancel` | `{}` | 200 Run (đơn về `CONTACTED`). Đã hủy → 200. Đã tới → 409 |
| PATCH | `/me/runs/:id/km` | `{ editedMeters }` | 200 Run. Sau hết ngày giao (giờ VN) → 409 `KM_LOCKED` |
| GET | `/runs/:id/photo` | | `image/jpeg`; nhân viên chỉ xem ảnh lượt của mình |

Run:

```json
{
  "id": "uuid", "orderId": "uuid",
  "startedAt": "ISO", "arrivedAt": "ISO | null", "cancelledAt": "ISO | null",
  "cancelReason": "COURIER | REASSIGNED | UNASSIGNED | ORDER_CANCELLED | null",
  "gpsMeters": 3400, "editedMeters": null, "editReason": "", "gpsState": "OK | GAP | NONE",
  "hasPhoto": true, "photoTakenAt": "ISO | null", "photoLat": 10.77, "photoLng": 106.69
}
```

CourierOrder (Phase 3) thêm `run`: Run đang mở hoặc đã tới gần nhất, hoặc `null`.

## Quản lý (`@Roles('ADMIN')`)

| Method | Path | Ghi chú |
|---|---|---|
| GET | `/orders` | Thêm lọc `status=ON_THE_WAY`, `status=ARRIVED`, `late=1`. Mỗi đơn thêm `run` (Run hoặc null), `late` (`SOON` \| `LATE` \| null), `arrivedLateMinutes` (số hoặc null) |
| GET | `/orders/:id` | Như trên; lịch sử có `RUN_STARTED`, `RUN_CANCELLED`, `ARRIVED`, `KM_EDITED` |
| GET | `/routes?courierId&day` | Mỗi điểm dừng thêm `run`, `late`, `arrivedLateMinutes` |
| PATCH | `/runs/:id/km` | `{ editedMeters, reason (3–200 ký tự) }` → 200 Run; ghi `KM_EDITED` |
| GET | `/runs/:id/photo` | Xem mọi ảnh |

## Chia đơn với đơn đang chạy

`POST /orders/assign` và `POST /orders/unassign` (Phase 3) xử lý theo lô: đơn `ON_THE_WAY` được chia lại hoặc bỏ chia, lượt chạy đóng với lý do `REASSIGNED` hoặc `UNASSIGNED`; đơn `ARRIVED` nằm trong `skipped` với `reason: 'ARRIVED'`. `POST /orders/:id/cancel` hủy được cả đơn `ON_THE_WAY` (lượt đóng với `ORDER_CANCELLED`) và `ARRIVED`; nhân viên nhận thông báo hủy như Phase 3.

## Bảng quyền

Thêm vào `permission-matrix.e2e-spec.ts` và `route-permissions.e2e-spec.ts`: `POST /me/runs`, `POST /me/runs/:id/points`, `POST /me/runs/:id/arrive`, `POST /me/runs/:id/cancel`, `PATCH /me/runs/:id/km`, `PATCH /runs/:id/km`, `GET /runs/:id/photo`.
