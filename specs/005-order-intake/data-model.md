# Data Model: Gói, bảng giá và nhận đơn

Tiền là số nguyên VND. Thời gian lưu UTC, ngày cúng lưu kiểu ngày.

## Package (`packages`)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| id | uuid | |
| name | text, duy nhất | |
| priceVnd | int ≥ 0 | Giá hiện hành |
| isActive | bool | Ngừng dùng thì không hiện khi tạo đơn |
| sortOrder | int | Thứ tự hiển thị |

## CeremonyTemplate (`ceremony_templates`) và TemplateItem (`template_items`)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| id, name (duy nhất), isActive | | |
| items | TemplateItem[] | `position`, `name`, `unit`, `quantity` int ≥ 1, `note` |

## Customer (`customers`)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| id, name | | |
| phones | text[] | Số đầu là số chính, mỗi số 10 chữ số |

Khách được tìm lại theo số chính; chưa có thì tạo mới.

## Order (`orders`) và OrderItem (`order_items`)

| Trường | Kiểu | Ghi chú |
|---|---|---|
| id | uuid | |
| number | int tự tăng, duy nhất | Mã hiển thị `DH` + 6 chữ số |
| customerId | uuid | |
| customerName, phones | text, text[] | Lưu lại lúc tạo |
| district | text | Thuộc danh sách quận/huyện |
| address | text | Bắt buộc |
| ceremonyDate | date | Bắt buộc |
| ceremonyTime | text `HH:mm` hoặc rỗng | |
| packageId | uuid hoặc rỗng | |
| packageName, priceVnd | text, int ≥ 0 | Lưu lại lúc tạo |
| templateId | uuid hoặc rỗng | |
| templateName | text | |
| depositVnd | int, 0 ≤ cọc ≤ giá | |
| gifts, note | text | |
| staffLabel | text | Cột Nhân viên trong file, chỉ tham khảo |
| source | `MANUAL`, `MESSAGE`, `EXCEL` | |
| status | `NEW`, `CANCELLED` | |
| importId | uuid hoặc rỗng | |
| createdById | uuid | Quản lý tạo |
| items | OrderItem[] | Như TemplateItem, thuộc riêng đơn |

Chỉ sửa và hủy được khi `status = NEW`. Không xóa.

## OrderImport (`order_imports`)

`id`, `fileName`, `createdById`, `rowCount`, `savedCount`, `skippedCount`, `createdAt`.

## Chuyển trạng thái

`NEW → CANCELLED`. Phase 3 thêm các trạng thái sau `NEW`.
