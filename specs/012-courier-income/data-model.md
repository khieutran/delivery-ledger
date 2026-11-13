# Data Model: Tab Thu nhập (Phase 012)

Không thêm bảng hay cột. Mọi số suy ra từ dữ liệu Phase 6 (xem `specs/011-order-completion/data-model.md`).

## Nguồn

| Bảng | Dùng | Ghi chú |
|---|---|---|
| `order_wages` | đơn hoàn thành của nhân viên: `day` (ngày giao), `orderFeeVnd`, `kmFeeVnd`, `totalVnd`, `meters`, `firstOfDay`, `shiftId` | `shiftId IS NULL` = chờ chốt ca |
| `order_completions` | `completedAt` để sắp đơn trong ngày | |
| `orders` | mã đơn (`number`), tên khách | |
| `shifts` | ca đã chốt: `closedAt`, `orderCount`, `wageVnd` | trạng thái đối soát suy ra như Phase 6 |

## Ngày thu nhập (đọc)

| Trường | Ý nghĩa |
|---|---|
| day | `YYYY-MM-DD` theo giờ VN |
| orders[] | đơn có `order_wages.day = day`, sắp theo `completedAt`: id, code, customerName, completedAt, firstOfDay, orderFeeVnd, kmFeeVnd, meters, wageVnd, closed (= có shiftId) |
| wageVnd | tổng `totalVnd` của mọi đơn trong ngày (cả chờ chốt ca) |
| pending | true nếu có đơn của ngày chưa vào ca |
| shifts[] | ca có `closedAt` trong ngày (giờ VN): id, closedAt, orderCount, wageVnd, reconciled |

## Tháng thu nhập (đọc)

| Trường | Ý nghĩa |
|---|---|
| month | `YYYY-MM` |
| wageVnd, orderFeeVnd, kmFeeVnd, orderCount | chỉ đơn có `day` trong tháng và `shiftId IS NOT NULL` |
| dayCount | số ngày (`day`) có ít nhất một đơn đã vào ca |
| pending.orderCount, pending.wageVnd | đơn có `day` trong tháng và `shiftId IS NULL` |
| days[] | mỗi ngày có đơn: `{ day, status }`, `CLOSED` nếu có đơn đã vào ca, ngược lại `PENDING` |
| shifts[] | ca có `closedAt` trong tháng (giờ VN), mới nhất trước: id, closedAt, orderCount, wageVnd, reconciled |

Quy tắc: số tiền là số nguyên VND do máy chủ cộng; app không cộng lại.

## Trên máy (Hive)

- Box mới `income_cache`: khóa `day:YYYY-MM-DD`, `month:YYYY-MM` hoặc `shift:current` → `{ json, fetchedAt }`. Xóa khi đăng xuất.
- Trạng thái mở/đóng hai mục của tab Giao hàng: không lưu (mỗi lần mở app về mặc định).
