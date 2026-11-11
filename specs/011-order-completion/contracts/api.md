# Contract: API Phase 6

Lỗi theo định dạng chung `{ code, message }`. Tiền là số nguyên VND. Mọi route khai báo quyền; thêm vào `permission-matrix.e2e-spec.ts`.

## Nhân viên (COURIER)

### `POST /me/orders/:id/photos`

Thân: `{ id: uuid, kind: "BEFORE"|"AFTER"|"OVERVIEW"|"EXTRA"|"TRANSFER", data: base64 (≤ 1,5 MB), takenAt: ISO, lat?, lng?, accuracy? }`

- 201 tạo mới, 200 nếu `id` đã có (cùng đơn, cùng người) → `{ id, kind, takenAt }`.
- 404 đơn không có hoặc không phải của mình; 409 `ORDER_NOT_ARRIVED` khi đơn không ở `ARRIVED`; 400 ảnh quá lớn, loại sai.

### `POST /me/orders/:id/complete`

Thân: `{ id: uuid, completedAt: ISO, photoIds: uuid[], method: "CASH"|"TRANSFER"|"NONE", cashVnd?: int, note?: string, transferPhotoId?: uuid }`

- 200 → đơn như `GET /me/orders/:id` (status `COMPLETED`, kèm `completion`, `wage`). Gửi lại cùng `id` trả cùng kết quả.
- 409 `ORDER_ALREADY_COMPLETED` khi đơn đã hoàn thành bằng bản khác (máy khác); app tải lại đơn.
- 400 `PHOTOS_MISSING` (thiếu BEFORE/AFTER/OVERVIEW, quá 5 ảnh báo cáo, ảnh không thuộc đơn hoặc chưa gửi), `PAYMENT_INVALID` (NONE khi còn phải thu > 0, thiếu ghi chú khi lệch, TRANSFER thiếu ảnh hay chưa cài tài khoản), 409 `ORDER_NOT_ARRIVED`, 404 không phải đơn của mình.
- Trong transaction: tạo bản hoàn thành, gắn ảnh, đơn `COMPLETED`, sự kiện `COMPLETED`, tính công và tính lại đơn đầu của ngày (research R2).

### `GET /me/orders`, `GET /me/orders/:id` (sửa)

Thêm: `dueVnd`, `completion: { completedAt, method, cashVnd, transferVnd, note, photos: [{ id, kind }] } | null`, `wage: { firstOfDay, meters, missingKm, orderFeeVnd, kmFeeVnd, totalVnd, shiftId } | null`.

### `GET /me/payment-account`

→ `{ bankBin, bankName, bankAccount, bankAccountName } | null` (null khi chưa cài).

### `GET /me/shift`

→ `{ orders: [{ id, code, customerName, method, cashVnd, wageVnd }], cashVnd, wageVnd, dueVnd, openCount }` cho các đơn hoàn thành chưa vào ca; `openCount` = số đơn còn trên tab Đang giao (CONTACTED, ON_THE_WAY, ARRIVED, ngày giao ≤ hôm nay).

### `POST /me/shifts`

Thân `{ id: uuid }` → 201 / 200 (gửi lặp) `{ id, closedAt, orderCount, cashVnd, wageVnd, dueVnd, reconciled: false }`. 409 `SHIFT_ORDERS_OPEN` (kèm `openCount`), 409 `SHIFT_EMPTY`.

### `GET /me/shifts`

→ các ca đã chốt, mới nhất trước, có `reconciled`.

## Quản lý (ADMIN)

### `GET /orders?status=COMPLETED&reconciled=false&assigneeId=&from=&to=` (sửa)

Lọc thêm `reconciled`. Dòng đơn thêm `completion` (method, cashVnd, transferVnd), `wage.totalVnd`, `shiftId`, `reconciliationNumber`.

### `GET /orders/:id` (sửa)

Thêm `completion` đầy đủ (ảnh có loại và id), `wage` đầy đủ kèm mức giá áp dụng, `shift`, `reconciliation`.

### `GET /completion-photos/:id`

Ảnh JPEG. ADMIN hoặc nhân viên đang giữ đơn.

### `GET /wage-rates`, `POST /wage-rates`

`POST` thân `{ firstOrderVnd, nextOrderVnd, freeMeters, perKmVnd, effectiveFrom: "yyyy-MM-dd" }`; 400 khi số âm hoặc ngày trước hôm nay. `GET` → `{ current, history: [...] }` kèm người tạo.

### `GET /settings`, `PUT /settings` (sửa)

Thêm `bankBin`, `bankAccount`, `bankAccountName` (không gửi thì giữ giá trị cũ, như `lateMinutes`); `bankBin` phải có trong danh sách ngân hàng hỗ trợ; gửi cả ba chuỗi rỗng để xóa.

### `GET /shifts?courierId=&from=&to=`

→ ca đã chốt với nhân viên, ba số, `reconciled`.

### `POST /reconciliations/preview`

Thân `{ orderIds: uuid[] (1–200) }` → `{ orderCount, cashVnd, transferCount, transferVnd, wageVnd, dueVnd, unshiftedCount, alreadyReconciled: uuid[] }`.

### `POST /reconciliations`

Thân `{ id: uuid, orderIds, receivedVnd: int, note?: string, transfersChecked: true }` → 201 phiếu đầy đủ. 409 `ALREADY_RECONCILED` (kèm danh sách), 400 đơn chưa hoàn thành, thiếu ghi chú khi lệch, `transfersChecked` khác true. Gửi lặp cùng `id` trả phiếu đã có.

### `GET /reconciliations`, `GET /reconciliations/:id`

Danh sách phiếu (số, ngày, người tạo, số đơn, phải nộp, thực nhận) và chi tiết kèm đơn.
