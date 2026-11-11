# Research: Hoàn thành đơn, thu tiền và tính công (Phase 6)

Ngày: 2026-11-11. Đọc code trên nhánh `011-order-completion` (tách từ `010-ui-polish`).

## Hiện trạng liên quan

- Trạng thái đơn: `NEW, ASSIGNED, CONTACTED, ON_THE_WAY, ARRIVED, CANCELLED`. Lượt chạy (`Run`) giữ `gpsMeters`, `editedMeters`; ảnh tới nơi (`RunPhoto`) gửi base64 trong JSON, tối đa 1,5 MB, giới hạn thân yêu cầu 3 MB (`main.ts`); ảnh lưu đĩa qua `PhotoStore`, xóa sau 12 tháng bởi `RetentionService`.
- Tuyến: `RoutesService.forCourier(courierId, day)` trả thứ tự dừng (đã chốt theo `Route.orderIds`, đơn mới thêm xếp sau theo giờ đồng ý).
- App: hàng chờ chạy đơn `RunQueue` (Hive, gửi tuần tự, mã do app sinh để không trùng), máy ảnh `SystemCamera` (chỉ chụp, 1600 px, chất lượng 70).
- Cài đặt công ty: một dòng `CompanySettings` (tên, địa chỉ, ngưỡng trễ).
- Không có tip ở code mới (chỉ có ở app cũ đã thay).

## R1. Gửi ảnh báo cáo: từng ảnh một, rồi gửi hoàn thành

**Decision**: Mỗi ảnh gửi riêng `POST /me/orders/:id/photos` (mã ảnh do app sinh, base64 ≤ 1,5 MB, loại BEFORE/AFTER/OVERVIEW/EXTRA/TRANSFER). Khi đủ ảnh, app gửi `POST /me/orders/:id/complete` với mã bản hoàn thành do app sinh, danh sách mã ảnh và thanh toán. Máy chủ kiểm đủ ba loại bắt buộc, đúng nhân viên, đơn đang `ARRIVED`; gửi lại cùng mã trả về bản đã có. Ảnh đã gửi mà không thuộc bản hoàn thành nào sau 7 ngày thì bị dọn.

**Rationale**: 5 ảnh báo cáo + 1 ảnh chuyển khoản vượt giới hạn 3 MB nếu gửi một lần; gửi từng ảnh hợp với hàng chờ mất mạng (ảnh nào gửi rồi không gửi lại).

**Alternatives considered**: Nâng giới hạn thân yêu cầu lên 10 MB (một yêu cầu lớn dễ đứt khi mạng yếu, phải gửi lại cả bó); multipart (thêm cách gửi mới, khác Phase 5).

## R2. Công giao: hàm thuần ở máy chủ, lưu kết quả vào đơn

**Decision**:
- Hàm thuần `computeWage({ firstOfDay, meters, rate })` trả `{ orderFeeVnd, kmFeeVnd, totalVnd }`: phí đơn theo `firstOfDay`; phí km = `max(0, meters − freeMeters) × perKmVnd / 1000`, làm tròn tới đồng (`Math.round`); thiếu km (`meters == null`) thì phí km 0 và cờ `missingKm`.
- Bảng `wage_rates` (append-only): `firstOrderVnd, nextOrderVnd, freeMeters, perKmVnd, effectiveFrom (date), createdById`; mức áp dụng = dòng có `effectiveFrom` lớn nhất không sau ngày giao của đơn; nhiều dòng cùng ngày thì dòng tạo sau thắng. Migration tạo dòng mặc định 120.000 / 100.000 / 15.000 m / 5.000 hiệu lực từ 2026-01-01.
- Bảng `order_wages` (một dòng mỗi đơn hoàn thành): `day` (ngày giao), `firstOfDay`, `meters`, `orderFeeVnd`, `kmFeeVnd`, `totalVnd`, `rateId`, `missingKm`, `shiftId`, `note`.
- **Đơn đầu**: sau mỗi lần hoàn thành hoặc sửa km (đơn đã hoàn thành không bị lấy lại hay hủy nên không cần móc vào đó), `WagesService.recomputeDay(courierId, day)` lấy thứ tự tuyến từ `RoutesService.forCourier`, chọn đơn đứng đầu trong các đơn đã hoàn thành của ngày; chỉ cập nhật các dòng `shiftId IS NULL`; nếu đơn đang giữ mức đầu đã nằm trong ca đã chốt thì không chuyển và ghi `note` cho đơn bị ảnh hưởng.
- Khi km bị sửa (Phase 5 `editKm`, của nhân viên hoặc quản lý) và đơn đã hoàn thành, chưa vào ca: tính lại phí km; đã vào ca: ghi `note`.
- Mọi bước chạy trong một transaction cùng thao tác gây ra nó.

**Rationale**: Đúng nguyên tắc III (tiền ở máy chủ, lưu số tiền và mức áp dụng); hàm thuần dễ test biên; tính lại theo ngày đơn giản vì một ngày chỉ vài đơn.

**Alternatives considered**: Tính công lúc chốt ca (nhân viên không thấy công từng đơn ngay); lưu bảng giá dạng JSON trong `company_settings` (khó giữ lịch sử).

## R3. Ca làm

**Decision**: `POST /me/shifts` với mã ca do app sinh. Máy chủ (transaction, khóa theo nhân viên bằng `SELECT … FOR UPDATE` trên dòng `users`):
1. Từ chối `SHIFT_ORDERS_OPEN` nếu nhân viên còn đơn `CONTACTED | ON_THE_WAY | ARRIVED` có ngày giao ≤ hôm nay (giờ Việt Nam) — đúng nội dung tab Đang giao.
2. Từ chối `SHIFT_EMPTY` nếu không có đơn hoàn thành nào chưa vào ca.
3. Tạo `shifts` (cashVnd = tổng tiền mặt nhận, wageVnd = tổng công, dueVnd = cash − wage), gán `shiftId` cho các dòng công.
Gửi lại cùng mã trả ca đã có. `GET /me/shift` trả các đơn chưa vào ca, ba tổng tạm tính và `openCount`; `GET /me/shifts` trả lịch sử với trạng thái (Đã đối soát khi mọi đơn của ca đã thuộc phiếu).

App còn kiểm điều kiện trên máy (bản hoàn thành chờ gửi, đơn còn trên tab Đang giao) để tắt nút trước khi hỏi máy chủ.

**Alternatives considered**: Ca theo ngày cố định (không xử lý được đơn phát sinh sau khi chốt).

## R4. Phiếu đối soát

**Decision**: `POST /reconciliations/preview { orderIds }` trả tổng do máy chủ tính (tiền mặt, số đơn và tổng chuyển khoản, công, phải nộp, cờ đơn chưa vào ca). `POST /reconciliations { id, orderIds, receivedVnd, note, transfersChecked: true }` tạo phiếu số thứ tự tăng dần, gán `reconciliationId` cho các bản hoàn thành; đơn đã có phiếu → `409 ALREADY_RECONCILED` (cả phiếu bị từ chối). Không có sửa, xóa. Chỉ ADMIN.

**Rationale**: Quản lý thấy tổng đúng như máy chủ sẽ lưu; không tính tiền ở trình duyệt.

## R5. VietQR

**Decision**: Hàm thuần `vietQrPayload({ bin, account, amountVnd, content })` trong `packages/core` theo chuẩn EMVCo QR của NAPAS (VietQR): `00 01`, `01 12` (QR động có số tiền), `38` (GUID `A000000727`, tổ chức `BIN` + số tài khoản, dịch vụ `QRIBFTTA`), `53 704`, `54` số tiền, `58 VN`, `62/08` nội dung, `63` CRC-16/CCITT-FALSE. Nội dung = mã đơn, chỉ chữ số và chữ không dấu. Test bằng chuỗi mẫu tính tay và kiểm CRC. Vẽ mã bằng gói `qr_flutter` (thêm vào `packages/core` vì app và trang quản lý cùng dùng để xem trước). Danh sách ngân hàng là bảng tĩnh (tên ngắn, BIN) trong core.

**Rationale**: Tạo được khi mất mạng; không phụ thuộc dịch vụ ngoài (img.vietqr.io cần mạng và lộ số tài khoản cho bên thứ ba).

**Alternatives considered**: Ảnh QR từ `img.vietqr.io` (cần mạng); tự vẽ ma trận QR (nhiều code, dễ sai).

## R6. App: bản nháp hoàn thành và hàng chờ

**Decision**: Tính năng mới `apps/mobile/lib/features/completion/`:
- `CompletionDraftStore` (Hive box `completion_drafts`): theo đơn, giữ ảnh (bytes, loại, giờ, vị trí) và lựa chọn thanh toán đang nhập, để tắt app vẫn còn.
- `CompletionQueue` (Hive box `completion_ops`): khi bấm Xác nhận, chuyển bản nháp thành các thao tác: gửi từng ảnh rồi gửi hoàn thành; giống `RunQueue` (gửi tuần tự, thử lại 30 giây, `onRejected` khi 403/404/409 đơn không còn của mình, giữ ảnh 7 ngày).
- Màn `ReportPhotosScreen` (ba ô bắt buộc + 2 ô thêm), `PaymentScreen` (ba cách trả, VietQR, ảnh chuyển khoản), gọi từ thẻ và chi tiết đơn khi đơn `ARRIVED`.
- Tính năng `apps/mobile/lib/features/shift/`: `ShiftController`, `ShiftScreen` (mở từ tab Khác và từ nút trên đầu tab Đang giao khi tab trống).
- Thẻ trên tab Đang giao: `ARRIVED` → nút chính "Ảnh báo cáo" hoặc "Hoàn thành đơn"; `COMPLETED` → nhãn "Hoàn thành HH:mm · công X"; số "Đã giao" ở đầu tab đếm đơn Hoàn thành.

## R7. Trang quản lý

**Decision**: Chi tiết đơn có mục Hoàn thành (ảnh có nhãn, thanh toán, công, ca, phiếu). Tính năng mới `apps/admin/lib/features/reconciliation/`: trang Đối soát (lọc nhân viên, ngày; tick; thanh tổng gọi preview; tạo phiếu), danh sách và chi tiết phiếu, danh sách ca. Cài đặt có Tài khoản nhận tiền (xem trước VietQR 10.000đ) và Bảng giá công (mức hiện tại, lịch sử, thêm mức mới).

## R8. Lưu giữ và phân quyền

**Decision**: Ảnh báo cáo và ảnh chuyển khoản: 12 tháng (đề xuất trong spec, giống ảnh tới nơi); ảnh mồ côi 7 ngày; `RetentionService` mở rộng. `GET /completion-photos/:id` cho ADMIN và nhân viên đang giữ đơn. Bảng phân quyền `permission-matrix.e2e-spec.ts` thêm mọi route mới.

## R9. Kiểm thử

**Decision**: Backend: test thuần `computeWage` và `vietQr` (core) cho mọi biên FR-015; e2e cho hoàn thành (đủ ảnh, thiếu ảnh, sai trạng thái, gửi lặp, đơn bị lấy lại), công (đơn đầu theo tuyến, đơn đầu hoàn thành sau, hủy đơn đầu, sửa km trước/sau chốt ca, đổi bảng giá đúng ngày hiệu lực), ca (điều kiện, gửi lặp, số âm), phiếu (preview, tạo, đơn đã có phiếu, quyền). App: test widget và controller như Phase 5; chạy thử máy ảo theo quickstart.
