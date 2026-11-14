# Research: Tab Thu nhập và tab Giao hàng (Phase 012)

Ngày: 2026-11-13. Đọc code trên nhánh `012-courier-income` (tách từ `main` sau khi merge Phase 6).

## Hiện trạng liên quan

- Máy chủ (Phase 6): `order_wages` (một dòng mỗi đơn hoàn thành: `courierId`, `day` = ngày giao, `orderFeeVnd`, `kmFeeVnd`, `totalVnd`, `meters`, `firstOfDay`, `shiftId`), `shifts` (ca đã chốt: `closedAt`, ba số), `order_completions` (`completedAt`, `reconciliationId`). API nhân viên: `GET /me/shift` (ca đang mở: đơn chưa vào ca, ba tổng, `openCount`), `GET /me/shifts` (60 ca gần nhất, có `reconciled`), `POST /me/shifts`.
- App: `features/shift/` có `ShiftRepository`, `ShiftController` (điều kiện và lý do tắt Chốt ca, mã ca chống trùng), `ShiftScreen`; mở từ `MorePage` (`more-shift`) và nút `shift-open` trên `TodayView`. `HomeShell` có hai tab (`tab-orders`, `tab-more`) trong `IndexedStack`.
- `TodayView`: một `ReorderableListView.builder` có `header` (dòng ngày, Cả tuyến/Chốt ca); các đơn đã tới/hoàn thành là "cố định" đứng đầu, đơn chưa tới kéo được.
- Bản lưu trên máy: các box Hive mở trong `main.dart` (`assigned_orders`, `delivery_runs`, `completion_ops`, …).

## R1. API thu nhập: hai endpoint đọc, chỉ của nhân viên đang đăng nhập

**Decision**: Thêm vào module `earnings`:
- `GET /me/income/day?day=YYYY-MM-DD`: các đơn hoàn thành có `order_wages.day` = ngày đó (mã, khách, giờ hoàn thành, phí đơn, phí km, km, công, đơn đầu, `shiftId`), tổng công của ngày, cờ `pending` (còn đơn chưa vào ca), các ca có `closedAt` (giờ VN) trong ngày.
- `GET /me/income/month?month=YYYY-MM`: chỉ đơn đã vào ca (`shiftId IS NOT NULL`): `wageVnd`, `orderFeeVnd`, `kmFeeVnd`, `orderCount`, `dayCount`; phần chờ chốt ca `pending: { orderCount, wageVnd }`; `days: [{ day, status: CLOSED | PENDING }]` cho lịch; `shifts` có `closedAt` trong tháng (mới nhất trước) kèm `reconciled`.
- Tháng của đơn theo `order_wages.day` (ngày giao); tháng của ca theo `closedAt` giờ VN.
- Cộng bằng Prisma `groupBy`/`aggregate` trong service; quyền `@Roles('COURIER')`, lọc `courierId = user.id`; tham số sai dạng → 400.

**Rationale**: Nguyên tắc III (máy chủ cộng tiền), IV (chỉ thu nhập của mình). Hai endpoint khớp hai tab con; không thêm bảng mới vì mọi số suy ra từ `order_wages` và `shifts` đã khóa khi chốt ca.

**Alternatives considered**: Cộng trên app từ `/me/shifts` và `/me/orders` (vi phạm nguyên tắc III, thiếu phí km theo ngày); một endpoint tổng hợp cả năm (dữ liệu thừa, khó cache theo tháng).

## R2. Ca đang mở vẫn dùng API Phase 6

**Decision**: Tab con Ngày của hôm nay gọi `GET /me/shift` cho khối Ca đang mở (ba số, đơn chưa vào ca) và dùng lại `ShiftController` cho điều kiện và lý do tắt, chốt ca bằng `POST /me/shifts`. `GET /me/income/day` chỉ cung cấp danh sách đơn của ngày và ca đã chốt. Không đổi API chốt ca.

**Rationale**: Logic chốt ca đã có test ở Phase 6; tránh làm hai cách tính.

## R3. Gộp Ca làm vào tab Thu nhập, bỏ chỗ cũ

**Decision**: Tính năng mới `apps/mobile/lib/features/income/` (data: `income_repository.dart`, `income_models.dart`, `income_cache.dart`; presentation: `controllers/income_controller.dart`, `screens/income_screen.dart`, `widgets/day_view.dart`, `month_view.dart`, `month_calendar.dart`, `open_shift_card.dart`). `ShiftController`/`ShiftRepository` giữ ở `features/shift/data` và `presentation/controllers`; xóa `ShiftScreen`, mục `more-shift`, nút `shift-open`, tham số `onOpenShift` (chuẩn cấu trúc: thay xong thì xóa bản cũ cùng commit).

**Rationale**: Tab Thu nhập là một tính năng riêng (thu nhập theo ngày/tháng); ca làm là dữ liệu nó dùng. Không để hai đường vào cùng một việc (FR-011).

**Alternatives considered**: Đổi tên `features/shift` thành `features/income` (lẫn phần chốt ca với phần xem thu nhập, file lớn).

## R4. Tab giữa trong `HomeShell`

**Decision**: `IndexedStack` ba con theo thứ tự Giao Hàng, Thu nhập, Khác; `NavigationDestination` mới `tab-income` (icon ví, nhãn "Thu nhập"); mở app chọn chỉ số 0. Tab Thu nhập tải khi được chọn lần đầu và khi kéo để làm mới; sau khi chốt ca hoặc hoàn thành đơn thì tải lại tab con Ngày của hôm nay.

## R5. Hai mục Đang giao / Đã giao trong `TodayView`

**Decision**: Giữ `ReorderableListView.builder` cho mục Đang giao (đơn chưa Hoàn thành: đơn quá hạn mang sang, đơn đã tới cố định đầu, đơn chưa tới kéo được) và đưa tiêu đề mục Đang giao vào `header`; mục Đã giao (tiêu đề + thẻ Hoàn thành theo giờ hoàn thành) nằm ở `footer`, không kéo được. Trạng thái mở/đóng là biến trạng thái của `TodayView` (không lưu Hive), mặc định Đang giao mở, Đã giao đóng. Thu gọn mục Đang giao thì `itemCount` = 0. Tab trên đổi nhãn "Đang giao (n)" thành "Giao hàng (n)".

**Rationale**: `ReorderableListView` có sẵn `header` và `footer`; không phải viết lại kéo đổi thứ tự (FR-012).

**Alternatives considered**: `CustomScrollView` với `SliverReorderableList` cho từng mục (linh hoạt hơn nhưng phải viết lại phần kéo và kéo để làm mới).

## R6. Chịu mất mạng cho tab Thu nhập

**Decision**: Box Hive mới `income_cache` lưu JSON trả về gần nhất theo khóa `day:YYYY-MM-DD`, `month:YYYY-MM` và `shift:current` (kết quả `GET /me/shift` cho khối Ca đang mở), kèm giờ tải. `ShiftController` nhận bản lưu này: mất mạng thì hiện ba số đã tải gần nhất kèm báo chưa có mạng, Chốt ca tắt. Mất mạng thì hiện bản lưu và dòng "Chưa có mạng, số liệu lúc HH:mm"; không có bản lưu thì báo chưa có mạng. Chốt ca vẫn cần mạng (Phase 6). Đơn hoàn thành chưa gửi hiện trong tab con Ngày của hôm nay với "công tính sau khi gửi" lấy từ `CompletionController` (giống thẻ Phase 6). Xóa box khi đăng xuất cùng các box khác.

**Rationale**: Nguyên tắc V; cùng cách lưu với các box hiện có.

## R7. Lịch tháng

**Decision**: Widget lịch tự viết (`month_calendar.dart`): lưới 7 cột, tuần bắt đầu thứ Hai, ngày tháng trước/sau mờ; `CLOSED` tô tròn xanh đặc, `PENDING` viền nét đứt (vẽ bằng `CustomPainter`), hôm nay có vòng; ô bấm được ≥ 44 điểm; bấm ngày có đơn gọi `onOpenDay`. Hàng chọn tháng hiện 6 tháng gần nhất (tháng sau tháng hiện tại tắt), chọn năm ở đầu màn bằng menu các năm có dữ liệu (tối thiểu năm hiện tại).

**Rationale**: Không cần thêm thư viện lịch (nguyên tắc VIII); thiết kế đã duyệt đơn giản.

**Alternatives considered**: Gói `table_calendar` (thêm phụ thuộc, khó làm đúng kiểu nét đứt và chữ serif).

## R8. Ngày giờ

**Decision**: Mọi "hôm nay", ngày của ca theo giờ Việt Nam ở máy chủ (`+07:00`); app gửi `day`, `month` theo ngày VN tính từ `DateTime.now().toUtc().add(7h)`; test chạy cả với `TZ=UTC` (bài học CI Phase 006/008).

## R9. Kiểm thử

**Decision**: Backend e2e `income.e2e-spec.ts`: chỉ đơn trong ca đã chốt vào tổng tháng; phần chờ riêng; trạng thái ngày CLOSED/PENDING (gồm ngày có cả hai); ngày có hai ca; ca chốt sau nửa đêm thuộc ngày chốt, đơn thuộc ngày giao; tháng trống; tham số sai 400; nhân viên khác không thấy; quản lý 403; permission matrix thêm hai route. App: test model đọc đúng JSON máy chủ (bài học Phase 6), controller (cache khi mất mạng), widget tab Thu nhập (Ngày, Tháng, lịch, bấm ngày), `TodayView` hai mục, `HomeShell` ba tab, `MorePage` không còn Ca làm; màn 320 điểm chữ 1,5 lần. Máy ảo theo quickstart.
