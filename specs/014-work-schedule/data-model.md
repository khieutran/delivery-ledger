# Data Model: Lịch làm việc theo tuần (Phase 8)

Một migration `<ts>_014_work_schedule`. Thời điểm lưu UTC (`timestamptz`); ngày lưu kiểu `date` theo lịch Việt Nam.

## work_weeks

Nhân viên đã gửi lịch một tuần.

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `user_id` | uuid, FK users ON DELETE CASCADE | khóa chính cùng `week_start` |
| `week_start` | date | luôn là thứ Hai (CHECK `extract(isodow from week_start) = 1`) |
| `submitted_at` | timestamptz | lần gửi gần nhất, của nhân viên hoặc quản lý |
| `submitted_by_id` | uuid, FK users ON DELETE SET NULL | người gửi gần nhất |

- Không có dòng: **chưa đăng ký**. Có dòng mà tuần không có ca nào: **nghỉ cả tuần**.
- `version` của tuần (trả cho app, research R13) = thời điểm lớn nhất trong `work_weeks.submitted_at` và `work_days.updated_at` của 7 ngày đó.

## work_days

Ca của một ngày. Chỉ có dòng khi có ít nhất một ca hoặc có ghi chú.

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `user_id` | uuid, FK users ON DELETE CASCADE | khóa chính cùng `day` |
| `day` | date | |
| `morning` | boolean, mặc định false | ca sáng (đơn trước 12:00) |
| `afternoon` | boolean, mặc định false | ca chiều (đơn từ 12:00) |
| `note` | text, mặc định '' | ≤ 200 ký tự (CHECK) |
| `updated_by_id` | uuid, FK users ON DELETE SET NULL | |
| `updated_at` | timestamptz | |

Index: `(day)` cho bảng tuần của quản lý và kiểm chia đơn.

## work_day_changes

Lịch sử sửa, để tra khi có tranh cãi.

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `id` | uuid | |
| `user_id` | uuid, FK users ON DELETE CASCADE | nhân viên có lịch |
| `day` | date | |
| `actor_id` | uuid, FK users ON DELETE SET NULL | người sửa (nhân viên hoặc quản lý) |
| `before` | jsonb | `{ morning, afternoon, note }`, null nếu trước đó chưa có |
| `after` | jsonb | `{ morning, afternoon, note }` |
| `created_at` | timestamptz | |

Chỉ ghi khi ngày đó thật sự đổi.

## schedule_reminders

Chống nhắc trùng.

| Cột | Kiểu | Ghi chú |
|---|---|---|
| `week_start` | date, khóa chính | tuần được nhắc (thứ Hai kế tiếp) |
| `sent_at` | timestamptz | |

## notification_kind

Thêm `SCHEDULE_REMINDER`, `SCHEDULE_CHANGED`.

## Quy tắc

- **Tuần cho nhân viên**: chỉ tuần chứa hôm nay và tuần kế tiếp (giờ VN). Tuần khác: 400 `WEEK_OUT_OF_RANGE`.
- **Khóa**: ngày `D` khóa với nhân viên từ `(D − 1) 12:00` giờ VN (research R3). Quản lý không bị khóa.
- **Ca của đơn**: `ceremony_time < '12:00'` → sáng; còn lại → chiều; null → cả ngày (cần ít nhất một ca).
- **Khớp lịch**: nhân viên có `work_days` ngày đó với ca của đơn bằng true (đơn cả ngày: một trong hai ca).
- **Đơn đang giữ**: trạng thái ASSIGNED, CONTACTED, ON_THE_WAY, ARRIVED.
- **Không bỏ ca có đơn**: tắt ca X ngày D bị chặn nếu người đó đang giữ đơn ngày D thuộc ca X; đơn không giờ bị chặn khi tắt ca cuối cùng còn lại của ngày.
- **Điền nhanh**: bật cả hai ca cho 7 ngày của tuần, giữ ghi chú, đặt `work_weeks.submitted_*` là quản lý.
