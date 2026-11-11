# Data Model: Màn Giao Hàng mới

Không có bảng hay trường mới ở máy chủ. Các mô hình dưới đây chỉ ở app, tính từ dữ liệu sẵn có (đơn, tuyến, lượt chạy, cài đặt cảnh báo trễ).

## LateLevel (tính, không lưu)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| kind | `none` \| `soon` \| `late` | |
| minutes | int | `soon`: số phút còn, làm tròn lên; `late`: số phút trễ, làm tròn xuống, tối thiểu 1 |

Quy tắc `lateLevel(order, now, lateMinutes)`: đơn đã tới, đã hủy hoặc không có giờ hẹn → `none`. Gọi T là giờ hẹn theo giờ Việt Nam. `now ≥ T` → `late`; `T − lateMinutes ≤ now < T` → `soon`; còn lại `none`. Trạng thái đơn tính kèm thao tác chưa gửi trên máy (`RunController.statusOf`).

## DeliveryCardState (tính, không lưu)

| Trường | Nguồn |
|---|---|
| index | vị trí trong tuyến hôm nay (đơn quá hạn từ hôm trước không có số) |
| status | `waiting` (CONTACTED), `going` (ON_THE_WAY), `done` (ARRIVED) sau khi áp lượt chạy trên máy |
| late | LateLevel |
| primary | `start` (nền đặc nếu là đơn chưa tới đầu tiên và không có lượt đang chạy, còn lại chỉ viền), `arrive`, hoặc không có |
| movable | `status != done` và đơn thuộc ngày hôm nay |

## HeaderCounts (tính, không lưu)

- Đang giao: `waiting` = đơn hôm nay chưa tới (gồm đang chạy); `done` = đơn hôm nay đã tới; `late` = đơn hôm nay `LateLevel.late`.
- Chờ liên hệ: giữ cách đếm của Phase 3 cho Chờ liên hệ, Đã liên hệ, Chưa gọi được (đổi nhãn "Đã chia" thành "Chờ liên hệ").

## UpcomingDay (tính, có bản lưu)

| Trường | Nguồn |
|---|---|
| day | ngày hẹn > hôm nay của đơn Đã liên hệ đang giữ |
| orderCount | số đơn Đã liên hệ của ngày đó |
| route | `CourierRoute` của ngày đó (trạng thái Chưa chốt, Đã chốt, Cần chốt lại, lý do), lưu bản sao như Phase 4 |

Ngày mai hiện thành ô lớn có nút Chốt tuyến hoặc Xem tuyến; các ngày sau là dòng gọn, xếp ngày gần trước.

## PendingRouteOrder (lưu trong Hive, box tuyến hiện có)

| Khóa | Giá trị |
|---|---|
| `pendingOrder:<yyyy-MM-dd>` | danh sách id đơn theo thứ tự nhân viên vừa đổi, chưa gửi được |

Vòng đời: tạo khi thả thẻ sau khi đổi thứ tự; gửi `POST /me/route/confirm` ngay nếu có mạng; thành công thì xóa; lỗi mạng thì giữ và gửi lại ở lần tải thành công kế tiếp; `ROUTE_STALE` thì tải lại tuyến, áp thứ tự tương đối cho các đơn còn lại (đơn mới nối cuối), gửi lại một lần, rồi xóa; đăng xuất thì xóa cùng các bản lưu khác.
