# Data Model: Phase 1

## User (`users`, bổ sung)

| Trường | Kiểu | Ràng buộc |
|---|---|---|
| `password_hash` | text | Có thể rỗng cho dữ liệu cũ; rỗng thì không đăng nhập được |
| `must_change_password` | boolean | Mặc định `false` |
| `failed_login_count` | integer | Mặc định 0, không âm |
| `locked_until` | timestamptz | Có thể rỗng |

`is_active = false` nghĩa là tài khoản bị quản lý khóa. `locked_until` là tạm khóa do nhập sai, tách biệt với trạng thái này.

## Session (`sessions`, mới)

| Trường | Kiểu | Ràng buộc |
|---|---|---|
| `id` | UUID | Khóa chính |
| `user_id` | UUID | Khóa ngoại tới `users` |
| `token_hash` | text | Duy nhất, SHA-256 của mã phiên |
| `app` | enum `client_app` | `ADMIN_WEB`, `COURIER_APP` |
| `created_at` | timestamptz | Tự sinh |
| `last_used_at` | timestamptz | Cập nhật mỗi yêu cầu hợp lệ |
| `revoked_at` | timestamptz | Có thể rỗng |

Phiên hợp lệ khi chưa thu hồi, người dùng còn hoạt động, và `last_used_at` chưa quá 12 giờ với `ADMIN_WEB` hoặc 30 ngày với `COURIER_APP`.

## SecurityEvent (`security_events`, mới)

| Trường | Kiểu | Ràng buộc |
|---|---|---|
| `id` | UUID | Khóa chính |
| `type` | enum `security_event_type` | `LOGIN_SUCCESS`, `LOGIN_FAILURE`, `ACCOUNT_LOCKED`, `ACCOUNT_UNLOCKED`, `PASSWORD_RESET`, `PASSWORD_CHANGED` |
| `actor_user_id` | UUID | Có thể rỗng, người thực hiện |
| `target_user_id` | UUID | Có thể rỗng, người bị tác động |
| `created_at` | timestamptz | Tự sinh |

Không lưu mật khẩu hay mã phiên. Đăng nhập thất bại với số không tồn tại ghi `target_user_id` rỗng và không lưu số đã nhập.

## Chuyển trạng thái tài khoản

| Từ | Sự kiện | Đến |
|---|---|---|
| Mới tạo (`must_change_password = true`) | Đổi mật khẩu | Hoạt động |
| Hoạt động | Quản lý đặt lại mật khẩu | Phải đổi mật khẩu, thu hồi mọi phiên |
| Hoạt động | Quản lý khóa | Bị khóa, thu hồi mọi phiên |
| Bị khóa | Quản lý mở khóa | Hoạt động, xóa bộ đếm sai |
| Hoạt động | Sai 5 lần liên tiếp | Tạm khóa 15 phút |
