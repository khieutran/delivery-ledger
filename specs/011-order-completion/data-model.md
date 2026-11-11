# Data Model: Hoàn thành đơn, thu tiền và tính công

Tiền là số nguyên VND (`Int`). Ngày giao là `@db.Date` theo giờ Việt Nam. Mọi thay đổi qua một migration.

## Thay đổi enum

- `order_status`: thêm `COMPLETED` (chỉ từ `ARRIVED`).
- `order_event_type`: thêm `COMPLETED`, `WAGE_CHANGED` (công đổi vì đơn đầu hoặc km), `RECONCILED`.
- Mới `payment_method`: `CASH`, `TRANSFER`, `NONE`.
- Mới `completion_photo_kind`: `BEFORE`, `AFTER`, `OVERVIEW`, `EXTRA`, `TRANSFER`.

## CompanySettings (sửa)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| bankBin | String, mặc định "" | BIN ngân hàng VietQR (6 chữ số) |
| bankAccount | String, mặc định "" | Số tài khoản, 6–19 chữ số |
| bankAccountName | String, mặc định "" | Tên chủ tài khoản, chữ in hoa không dấu |

Rỗng cả ba = chưa cài; app tắt lựa chọn Chuyển khoản.

## WageRate `wage_rates` (mới, chỉ thêm, không sửa)

| Trường | Kiểu | Ràng buộc |
|---|---|---|
| id | uuid | |
| firstOrderVnd | Int | ≥ 0 |
| nextOrderVnd | Int | ≥ 0 |
| freeMeters | Int | ≥ 0 (15 km = 15000) |
| perKmVnd | Int | ≥ 0 |
| effectiveFrom | Date | ≥ hôm nay khi tạo qua API |
| createdById | uuid? | null với dòng mặc định |
| createdAt | timestamptz | |

Mức áp dụng cho ngày D: `effectiveFrom ≤ D`, lấy `effectiveFrom` lớn nhất rồi `createdAt` lớn nhất. Migration chèn dòng mặc định 120000 / 100000 / 15000 / 5000, hiệu lực 2026-01-01.

## CompletionPhoto `completion_photos` (mới)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| id | uuid | do app sinh, khóa chính (gửi lặp không trùng) |
| orderId | uuid → orders | |
| courierId | uuid → users | người gửi |
| kind | completion_photo_kind | |
| fileName | text | tên file do máy chủ đặt |
| takenAt | timestamptz | |
| lat, lng, accuracy | Float? | |
| sizeBytes | Int | ≤ 1.500.000 |
| completionId | uuid? → order_completions | null tới khi hoàn thành; null quá 7 ngày thì dọn |
| createdAt | timestamptz | dọn sau 365 ngày |

## OrderCompletion `order_completions` (mới)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| id | uuid | do app sinh |
| orderId | uuid → orders, unique | một đơn một bản |
| courierId | uuid → users | |
| completedAt | timestamptz | giờ trên máy lúc bấm Xác nhận |
| dueVnd | Int | còn phải thu lúc hoàn thành = max(0, giá − cọc) |
| method | payment_method | NONE chỉ khi dueVnd = 0 |
| cashVnd | Int | ≥ 0; CASH: tiền thực nhận; TRANSFER, NONE: 0 |
| transferVnd | Int | TRANSFER: = dueVnd; khác: 0 |
| note | text | bắt buộc khi CASH và cashVnd ≠ dueVnd; ≤ 200 ký tự |
| reconciliationId | uuid? → reconciliations | |
| createdAt | timestamptz | |

Ràng buộc kiểm ở máy chủ: đủ một ảnh mỗi loại BEFORE, AFTER, OVERVIEW; tổng ảnh báo cáo (không tính TRANSFER) 3–5; TRANSFER có đúng 1 ảnh TRANSFER.

## OrderWage `order_wages` (mới)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| orderId | uuid → orders, khóa chính | |
| courierId | uuid → users | |
| day | Date | ngày giao của đơn |
| firstOfDay | Boolean | |
| meters | Int? | số đã sửa, không thì GPS của lượt đã Tới nơi |
| missingKm | Boolean | |
| orderFeeVnd, kmFeeVnd, totalVnd | Int | |
| rateId | uuid → wage_rates | |
| shiftId | uuid? → shifts | |
| note | text | ghi chú thay đổi sau khi ca đã chốt |
| updatedAt | timestamptz | |

Chỉ dòng `shiftId IS NULL` được tính lại.

## Shift `shifts` (mới)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| id | uuid | do app sinh |
| courierId | uuid → users | |
| closedAt | timestamptz | |
| orderCount | Int | |
| cashVnd, wageVnd | Int | tổng của các đơn trong ca |
| dueVnd | Int | cash − wage, có thể âm |

Trạng thái suy ra: Đã đối soát khi mọi bản hoàn thành của các đơn trong ca có `reconciliationId`.

## Reconciliation `reconciliations` (mới)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| id | uuid | do trang quản lý sinh |
| number | Int, tự tăng, unique | số phiếu |
| createdById | uuid → users | |
| createdAt | timestamptz | |
| orderCount | Int | |
| cashVnd, transferVnd, wageVnd, dueVnd | Int | do máy chủ cộng |
| transferCount | Int | |
| receivedVnd | Int | tiền mặt thực nhận (âm = công ty trả nhân viên) |
| note | text | bắt buộc khi receivedVnd ≠ dueVnd |

## Chuyển trạng thái đơn

`ARRIVED → COMPLETED` (nhân viên giữ đơn, đủ ảnh). `COMPLETED` không đổi tiếp; không lấy lại, không hủy, không chia lại (máy chủ từ chối như với `ARRIVED`).

## Trên máy (Hive)

- `completion_drafts`: khóa mã đơn → ảnh (bytes base64, loại, giờ, vị trí, mã ảnh), cách trả, tiền mặt, ghi chú.
- `completion_ops`: hàng chờ thao tác (ảnh, hoàn thành, ca) theo thứ tự; giữ ảnh 7 ngày nếu bị từ chối.
