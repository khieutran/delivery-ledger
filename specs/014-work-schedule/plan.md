# Implementation Plan: Lịch làm việc theo tuần

**Branch**: `014-work-schedule` | **Date**: 2026-11-15 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/014-work-schedule/spec.md`; bản mẫu đã duyệt `specs/014-work-schedule/mock/lich-lam-viec.html`.

## Summary

Phase 8 gồm bốn phần:
- **Nhân viên đăng ký ca sáng, ca chiều** cho tuần này và tuần kế tiếp, kèm ghi chú theo ngày. Gửi là có hiệu lực. Mỗi ngày khóa với nhân viên lúc 12:00 hôm trước (giờ Việt Nam); máy chủ là nơi quyết định khóa.
- **Quản lý xem lịch theo tuần** (số người mỗi ca mỗi ngày), bấm ngày thấy tên người làm, người nghỉ, người chưa đăng ký; sửa được mọi lúc, có "Điền nhanh: đủ 2 ca cả tuần".
- **Chặn chia đơn lệch lịch ở máy chủ**: chia, chia lại, đổi ngày giờ đơn đã chia. Không bỏ được ca đang có đơn. Hộp chia đơn hiện nhãn lịch và làm mờ người không chọn được.
- **Thông báo**: nhắc 08:00 Chủ nhật cho người chưa gửi lịch tuần kế tiếp (không gửi trùng khi máy chủ khởi động lại); báo nhân viên khi quản lý sửa lịch.

Quyết định chi tiết ở [research.md](./research.md).

## Technical Context

- **Language/Version**: Dart 3, Flutter 3.38.10 (app nhân viên, trang quản lý, `packages/core`); TypeScript, NestJS, Prisma 7.10 (backend).
- **Primary Dependencies**: dùng lại Hive, FCM qua `NotificationsService`, luồng chia đơn `AssignmentService`. **Không thêm thư viện mới** (bộ hẹn giờ dùng `setInterval` như `RetentionService`).
- **Storage**:
  - PostgreSQL, một migration: bảng `work_weeks`, `work_days`, `work_day_changes`, `schedule_reminders`; enum `notification_kind` thêm `SCHEDULE_REMINDER`, `SCHEDULE_CHANGED`.
  - App nhân viên: Hive box mới `schedule_cache`.
- **Testing**: Jest (unit hàm khóa ngày và ca của đơn, e2e API, bảng phân quyền, bộ nhắc); `flutter test` hai app; máy ảo Android và trang quản lý bản release theo quickstart, chạy test ngày giờ với `TZ=UTC`.
- **Target Platform**: Android (app nhân viên), Flutter Web (trang quản lý), máy chủ Docker.
- **Project Type**: mobile-app + web-app + API.
- **Performance Goals**: `GET /schedules` của một tuần dưới 300 ms với khoảng 10 nhân viên; thông báo tới máy trong 1 phút (SC-004); nhân viên đăng ký một tuần dưới 1 phút (SC-001).
- **Constraints**:
  - Giờ khóa và ca của đơn tính theo `Asia/Ho_Chi_Minh` ở máy chủ, không tin giờ của máy nhân viên.
  - Phân quyền ở backend (IV); chặn chia đơn ở backend, trang quản lý chỉ hiển thị.
  - Xem lịch được khi mất mạng; gửi lịch cần mạng (spec FR-011).
- **Scale/Scope**: 4 bảng mới, 2 giá trị enum mới; app nhân viên 1 màn mới, 2 màn sửa; trang quản lý 1 mục mới, 2 màn sửa.

## Constitution Check

| Nguyên tắc | Đánh giá |
|---|---|
| I. Đặc tả trước | Spec và bản mẫu đã duyệt (2026-11-15); tasks → analyze → chờ duyệt mới code. Đạt |
| II. Test trước | tasks đặt test (unit giờ khóa, ca của đơn; e2e API; `fromJson` trên JSON thật; widget) trước code, thấy đỏ trước. Đạt |
| III. Tiền do server tính | Không đụng tiền. Lịch không dùng để tính công (spec Assumptions). Không áp dụng |
| IV. Phân quyền ở backend | `/me/schedule` `@Roles('COURIER')` chỉ lịch của mình; `/schedules` `@Roles('ADMIN')`; bảng phân quyền thêm mọi route mới; chặn chia đơn ở máy chủ. Đạt |
| V. Chịu được mất mạng | Bản lưu `schedule_cache` để xem; gửi lịch cần mạng và báo rõ (spec chốt gửi phải có mạng vì giờ khóa do máy chủ quyết). Đạt |
| VI. Trung tính, không bí mật | Không có dữ liệu công ty mới; seed và test dùng tên giả. Đạt |
| VII. Riêng tư vị trí | Không thu vị trí. Không áp dụng |
| VIII. Đơn giản, lát dọc | Không thêm thư viện, không hàng đợi việc ngoài; bộ nhắc là một vòng kiểm mỗi phút trong máy chủ, chống trùng bằng một dòng `schedule_reminders`. Mỗi user story là một lát dọc. Đạt |
| IX. Cấu trúc nhất quán | Backend thêm module `schedules`; hàm thuần giờ khóa và ca của đơn nằm trong module này, `orders` gọi qua service. App thêm tính năng `schedule` ở cả hai app. Đạt |

Không có vi phạm cần ghi ở Complexity Tracking.

**Kiểm lại sau thiết kế**: data-model và contracts giữ đúng các điểm trên. Hành vi "gửi lịch cần có mạng" khác cách lưu chờ của thao tác giao hàng; lý do ở R7.

## Project Structure

### Documentation (this feature)

```text
specs/014-work-schedule/
├── spec.md
├── plan.md               # file này
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── api.md
│   └── ui.md
├── mock/lich-lam-viec.html   # bản mẫu đã duyệt
├── checklists/requirements.md
└── tasks.md              # /speckit-tasks
```

### Source Code (repository root)

```text
backend/
├── prisma/schema.prisma + migrations/<ts>_014_work_schedule/   # 4 bảng, 2 giá trị enum
├── src/schedules/                                # MỚI
│   ├── week.ts + week.spec.ts                    # hàm thuần: tuần của ngày, giờ khóa, ca của đơn (giờ VN)
│   ├── schedule-clock.ts                         # "bây giờ" của phần lịch; SCHEDULE_FAKE_NOW cho e2e (R12)
│   ├── schedules.service.ts                      # đọc/ghi lịch, lịch sử sửa, kiểm ca đã có đơn, kiểm đơn khớp lịch
│   ├── courier-schedule.controller.ts            # GET/PUT /me/schedule (COURIER)
│   ├── schedules.controller.ts                   # GET /schedules, PUT /schedules/:userId/days/:date, POST /schedules/:userId/fill (ADMIN)
│   ├── schedule-reminder.service.ts             # nhắc 08:00 Chủ nhật, chống trùng
│   ├── dto/schedule.dto.ts
│   └── schedules.module.ts                       # export SchedulesService
├── src/orders/
│   ├── assignment.service.ts                     # SỬA: chặn SCHEDULE_CONFLICT; assignees trả nhãn lịch theo orderIds
│   ├── orders.controller.ts, dto/…               # SỬA: tham số orderIds cho /orders/assignees
│   └── orders.service.ts                         # SỬA: đổi ngày/giờ đơn đang giữ phải khớp lịch
├── src/notifications/messages.ts                 # SỬA: tin SCHEDULE_REMINDER, SCHEDULE_CHANGED
├── src/seed/seed.ts                              # SỬA: lịch giả cho nhân viên giả (tuần này, tuần sau)
└── test/
    ├── schedules.e2e-spec.ts                     # MỚI: nhân viên và quản lý
    ├── schedule-assignment.e2e-spec.ts           # MỚI: chặn chia, chia lại, đổi giờ; nhãn assignees
    ├── schedule-reminder.e2e-spec.ts             # MỚI: nhắc đúng người, không trùng
    ├── (các e2e chia đơn hiện có)                # SỬA: tạo lịch trước khi chia
    └── permission-matrix.e2e-spec.ts             # SỬA

apps/admin/lib/
├── app/app.dart                                  # SỬA: mục Lịch làm việc (sau Thông báo)
├── features/schedule/                            # MỚI
│   ├── data/schedule_repository.dart             # lịch tuần, sửa ngày, điền nhanh
│   └── presentation/screens/schedule_page.dart   # hàng 7 ngày + chi tiết ngày + sửa
└── features/orders/
    ├── data/assignment_repository.dart           # SỬA: nhãn lịch, lỗi SCHEDULE_CONFLICT
    └── presentation/widgets/assign_dialog.dart   # SỬA: nhãn, làm mờ người không có lịch

apps/mobile/lib/
├── main.dart                                     # SỬA: box schedule_cache; đăng xuất xóa
├── app/home_shell.dart                           # SỬA: mở route schedule?week=…
├── features/push/push_service.dart               # SỬA: nhận route schedule?week=YYYY-MM-DD
├── features/schedule/                            # MỚI
│   ├── data/schedule_models.dart, schedule_repository.dart, schedule_cache.dart
│   └── presentation/controllers/schedule_controller.dart, screens/schedule_screen.dart
└── features/more/presentation/screens/more_page.dart  # SỬA: mục Lịch làm việc đầu tab Khác

apps/*/test/…                                     # phản chiếu lib/, gồm test fromJson trên JSON của contracts/api.md
```

**Structure Decision**:
- Backend thêm module `schedules`. `orders` gọi `SchedulesService.checkOrders(...)` để chặn, không đọc thẳng bảng lịch (giữ ranh giới module).
- Hai app thêm tính năng `schedule`. App nhân viên dùng một box Hive riêng.
- Không có thư mục cấp gốc mới.

## Complexity Tracking

Không có.
