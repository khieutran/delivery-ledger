# Data Model: Làm mới các màn app nhân viên

Không đổi schema Hive. Vẫn dùng `OrderModel`, `DeliveryModel`, `CustomerModel`, `MonthlyIncomeSummary`.

## Trạng thái hiển thị của đơn

| Trạng thái trong dữ liệu | Nhãn | Bắt đầu | Hoàn thành | Sửa |
|---|---|---|---|---|
| Chờ giao | Chờ Giao | Có | Có, như bản cũ | Có |
| Đang giao | Đang Giao | Không | Có | Có |
| Đã giao | Đã Giao | Không | Không | Không |
| Đã hủy | Đã Hủy | Không | Không | Không |

Quy tắc tiền giữ nguyên trong `FeeCalculator`.
