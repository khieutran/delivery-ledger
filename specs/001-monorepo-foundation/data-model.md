# Data Model: Phase 0

## User (`users`)

| Trường | Kiểu | Ràng buộc |
|---|---|---|
| `id` | UUID | Khóa chính, tự sinh |
| `full_name` | text | Bắt buộc, không rỗng |
| `phone` | text | Bắt buộc, duy nhất, 10 chữ số |
| `role` | enum `user_role` | Bắt buộc: `ADMIN`, `COURIER` |
| `is_active` | boolean | Mặc định `true` |
| `created_at` | timestamptz | Tự sinh, lưu UTC |
| `updated_at` | timestamptz | Tự cập nhật, lưu UTC |

Vai trò là enum vì chỉ có hai giá trị cố định. Khi cần phân quyền chi tiết hơn thì tách thành bảng riêng. Chưa có mật khẩu; Phase 1 thêm qua migration.

## Dữ liệu giả

| Vai trò | Họ tên | Số điện thoại |
|---|---|---|
| `ADMIN` | Quản Lý Mẫu | `0900000001` |
| `COURIER` | Nhân Viên Mẫu | `0900000002` |

Seed dùng `upsert` theo `phone`, nên chạy lại không tạo trùng.

## Trạng thái hệ thống

Không lưu trữ. Xem [contracts/health.openapi.yaml](./contracts/health.openapi.yaml).
