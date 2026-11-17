# Research: Lịch làm việc theo tuần (Phase 8)

## R1. Cách lưu lịch

- **Decision**: ba bảng.
  - `work_weeks(user_id, week_start)`: nhân viên đã gửi lịch tuần đó chưa (`submitted_at`). Có dòng mà không ca nào là "Nghỉ cả tuần"; không có dòng là "Chưa đăng ký".
  - `work_days(user_id, day)`: hai cột `morning`, `afternoon` và `note` (≤ 200 ký tự), người và giờ sửa gần nhất. Chỉ có dòng cho ngày có ca hoặc có ghi chú.
  - `work_day_changes`: mỗi lần đổi một ngày ghi ai đổi, lúc nào, trước và sau (JSON nhỏ).
- **Rationale**: truy vấn theo ngày (chia đơn) và theo tuần (bảng quản lý) đều đơn giản; phân biệt rõ "nghỉ" với "chưa đăng ký" (spec FR-003).
- **Alternatives**: một dòng mỗi tuần với mảng 14 ô (khó kiểm từng ngày, khó khóa theo ngày); một dòng mỗi ca (gấp đôi số dòng, không thêm lợi ích).

## R2. Tuần và giờ Việt Nam

- **Decision**: tuần bắt đầu thứ Hai. Ngày là kiểu `date` (không giờ). Mọi phép tính "bây giờ là ngày nào, mấy giờ" đổi tường minh sang `Asia/Ho_Chi_Minh` (+7, Việt Nam không có giờ mùa hè) trong hàm thuần `week.ts`, có tham số `now` để test.
- **Rationale**: theo ràng buộc của constitution; tránh lỗi khi máy chủ hay CI để UTC (đã gặp ở Phase 012).

## R3. Khóa theo ngày

- **Decision**: ngày `D` khóa với nhân viên khi `now_VN ≥ (D − 1 ngày) 12:00`. Máy chủ trả `lockedAt` cho từng ngày để app hiển thị; khi gửi, máy chủ tự kiểm lại và trả 409 `DAY_LOCKED` nếu nhân viên cố đổi ngày đã khóa. Quản lý không bị khóa.
- **Rationale**: đơn được gửi cho nhân viên trước 1 ngày để kiểm (quyết định của chủ dự án); máy chủ là nguồn đúng duy nhất về giờ.
- **Alternatives**: khóa cả tuần theo một hạn chót (chủ dự án không chọn).

## R4. Ca của đơn

- **Decision**: `ceremonyTime < "12:00"` → ca sáng; còn lại (kể cả buổi tối) → ca chiều; không có giờ → cả ngày, tức người đó cần đăng ký ít nhất một ca ngày đó.
- **Rationale**: chủ dự án chốt chỉ hai ca; lễ buổi tối vẫn do người làm ca chiều đi.

## R5. Chặn chia đơn lệch lịch

- **Decision**: `SchedulesService.conflicts(assigneeId, orders)` trả danh sách đơn lệch (mã đơn, ngày, ca). Gọi trong transaction ở:
  - `AssignmentService.assign` (chia mới và chia lại): có xung đột thì 409 `SCHEDULE_CONFLICT` kèm `conflicts`, không chia đơn nào (cả lô).
  - `OrdersService.update` khi đơn đang giữ đổi ngày hoặc giờ có mặt: 409 `SCHEDULE_CONFLICT`.
  - Đơn không có ngày giờ đổi, hay đơn đã chia trước phase này: không kiểm (spec Edge Cases).
- **Rationale**: chủ dự án chọn chặn hẳn; chia cả lô hoặc không chia gì để quản lý không phải đoán đơn nào đã chia.
- **Alternatives**: chia các đơn khớp, bỏ qua đơn lệch (dễ sót đơn).

## R6. Không bỏ được ca đang có đơn

- **Decision**: khi nhân viên hoặc quản lý tắt một ca, máy chủ tìm đơn đang giữ (ASSIGNED, CONTACTED, ON_THE_WAY, ARRIVED) của người đó cùng ngày, cùng ca (đơn không giờ tính cả hai ca nếu là ca cuối cùng còn lại của ngày); có thì 409 `SHIFT_HAS_ORDERS` kèm mã đơn.
- **Rationale**: giữ lịch và đơn luôn khớp, đúng với quy tắc chặn.

## R7. Gửi lịch khi mất mạng

- **Decision**: app lưu bản đã tải để xem; khi mất mạng nút Gửi báo "Cần có mạng để gửi lịch", không lưu chờ.
- **Rationale**: giờ khóa do máy chủ quyết; lưu chờ rồi gửi sau giờ khóa sẽ bị từ chối một cách khó hiểu. Spec FR-011 đã chốt gửi cần có mạng. Đăng ký lịch không phải thao tác giao hàng ngoài đường nên nguyên tắc V vẫn giữ.

## R8. Nhắc 08:00 Chủ nhật, không trùng

- **Decision**: `ScheduleReminderService` (theo kiểu `RetentionService`) chạy mỗi phút. Nếu bây giờ là Chủ nhật từ 08:00 tới trước 12:00 giờ VN và chưa có dòng `schedule_reminders(week_start = thứ Hai tuần kế tiếp)`, thì trong một transaction: chèn dòng đó (khóa chính chặn chạy song song), xếp thông báo `SCHEDULE_REMINDER` cho nhân viên đang hoạt động chưa có `work_weeks` tuần đó; sau commit thì gửi.
- **Rationale**: không thêm thư viện cron; khởi động lại máy chủ giữa chừng không gửi lần hai; máy chủ bật lại lúc 09:30 Chủ nhật vẫn nhắc (trước giờ khóa thứ Hai).
- **Alternatives**: `@nestjs/schedule` (thêm thư viện, vẫn phải tự chống trùng).

## R9. Thông báo khi quản lý sửa

- **Decision**: mỗi lần quản lý lưu một ngày, hoặc điền nhanh, xếp một thông báo `SCHEDULE_CHANGED` "Lịch làm việc đã được điều chỉnh" với `data.route = schedule?week=<thứ Hai>`. Nhân viên tự sửa thì không có thông báo.

## R10. Nhãn lịch trong hộp chia đơn

- **Decision**: `GET /orders/assignees` nhận thêm `orderIds`; mỗi nhân viên có `schedule: { state: OK | MISSING | UNREGISTERED, missing: [{ date, shift }] }`. Trang quản lý xếp OK lên trước, làm mờ các trạng thái khác và ghi lý do. Giữ tham số `dates` cũ cho số đơn đang giữ.
- **Rationale**: một nơi tính (máy chủ), trang quản lý chỉ hiển thị; cùng hàm với phần chặn ở R5.

## R11. Dữ liệu cũ và lúc mới đưa vào

- **Decision**: chưa nhân viên nào có lịch thì không chia được đơn (chủ dự án chọn chặn hẳn). Quản lý dùng "Điền nhanh: đủ 2 ca cả tuần". Seed dev tạo lịch giả tuần này và tuần sau cho các nhân viên giả để quickstart chạy được ngay. Các e2e chia đơn hiện có thêm bước tạo lịch.

## R12. Giờ giả cho test

- **Decision**: phần lịch lấy "bây giờ" qua một `ScheduleClock` duy nhất. Mặc định là giờ thật; biến môi trường `SCHEDULE_FAKE_NOW` (ISO-8601) đặt một mốc cố định, chỉ dùng cho e2e (`startServer` truyền qua `extraEnv`). Kiểm cấu hình từ chối biến này khi `APP_ENV=production`.
- **Rationale**: e2e chạy máy chủ ở tiến trình riêng nên không truyền `now` vào hàm được; cần giờ cố định để kiểm khóa ngày (11:59 và 12:00) và nhắc 08:00 Chủ nhật, kể cả "khởi động lại không gửi trùng" (dừng rồi bật lại máy chủ test với cùng mốc).
- **Alternatives**: đổi đồng hồ máy (không làm được trong CI); route debug để chạy nhắc (mở thêm bề mặt API không cần thiết).

## R13. Không ghi đè lặng lẽ chỗ quản lý vừa sửa

- **Decision**: `GET /me/schedule` trả `version` (thời điểm thay đổi gần nhất của tuần đó). `PUT` gửi kèm `baseVersion`; khác `version` hiện tại thì 409 `SCHEDULE_STALE`, không ghi gì. Khi khớp, máy chủ chỉ ghi các ngày khác giá trị hiện có.
- **Rationale**: nhân viên gửi đủ 7 ngày từ bản đã tải; không có kiểm này thì một ngày quản lý vừa sửa sẽ bị bản cũ đè lên mà không ai biết (analyze C2).
- **Alternatives**: bản lưu sau thắng (mất chỉnh sửa của quản lý); app chỉ gửi ngày đổi (vẫn đè nếu cả hai cùng đổi một ngày).
