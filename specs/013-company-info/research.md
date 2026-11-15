# Research: Tra cứu gói, mẫu bày trí, công ty và thông báo công ty (Phase 9)

Mỗi mục ghi: quyết định, lý do, phương án đã cân nhắc. Đọc kèm [spec.md](./spec.md) và bản mẫu đã duyệt `mock/tra-cuu.html`.

## R1. Hàng chuẩn của gói thay cho hàng hóa của mẫu

**Hiện trạng**: `template_items` giữ hàng hóa mặc định của mẫu. Trang quản lý tự điền hàng của mẫu vào đơn ở ba chỗ: form đơn khi chọn mẫu (`order_form_page.dart` `_chooseTemplate`), dán tin nhắn (`_applyParsed`) và nhập Excel (`order_input.dart` `draftToInput`). Máy chủ chỉ lưu `items` client gửi lên (`order-writer.ts`), không đọc `template_items`.

**Quyết định**:
- Thêm bảng `package_items` (tên, đơn vị, số lượng, ghi chú, thứ tự), cùng dạng `template_items`. Sửa qua `PATCH /packages/:id` với `items` (thay cả danh sách, như cách mẫu đang làm).
- Ba chỗ điền hàng ở trang quản lý đổi từ mẫu sang gói: chọn gói thì điền hàng chuẩn; đã sửa hàng thì hỏi lại trước khi thay (giữ đúng hộp thoại hiện có, đổi chữ). Chọn mẫu không còn đụng hàng hóa.
- Migration xóa bảng `template_items`. `POST/PATCH /templates` không nhận `items` nữa (gửi lên thì báo lỗi 400 để client cũ không âm thầm mất dữ liệu).
- Không chuyển dữ liệu `template_items` sang gói: mỗi gói dùng với nhiều mẫu, không có ánh xạ đúng. Dữ liệu hiện có là dữ liệu giả; seed nạp hàng chuẩn mẫu cho các gói.

**Lý do**: chủ dự án chốt "hàng hóa lấy từ gói, mẫu chỉ là cách bày" (2026-11-14). Giữ cùng dạng dữ liệu giúp dùng lại widget bảng hàng hóa của trang quản lý.

**Đã cân nhắc**: giữ `template_items` song song (gộp gói + mẫu) — chủ dự án chọn không; chuyển dữ liệu mẫu sang gói theo tên — không xác định được gói nào.

## R2. Bản hàng chuẩn lưu cùng đơn và cách so sánh

**Quyết định**:
- Thêm cột `orders.standard_items` (JSONB, có thể rỗng): bản chụp hàng chuẩn của gói. **Máy chủ** chụp từ `package_items` khi tạo đơn có `packageId`, và chụp lại khi `PATCH` đổi `packageId`. Client không gửi bản chụp.
- Đơn tạo trước phase này hoặc không có gói: `standard_items = null` → không so sánh.
- Phép so sánh làm ở máy chủ (`orders/item-diff.ts`, hàm thuần, có unit test), trả về cùng đơn cho cả app nhân viên và trang quản lý:
  - Khớp món theo **tên chuẩn hóa** (bỏ khoảng trắng thừa, chữ thường, dạng Unicode NFC; giữ dấu vì "Hoa" và "Họa" khác nhau).
  - Có trong đơn, không có trong chuẩn → `ADDED`.
  - Có trong chuẩn, không có trong đơn → món bớt (trả trong `removedItems`, theo thứ tự chuẩn).
  - Cùng tên, khác số lượng hoặc đơn vị → `CHANGED` kèm `fromQuantity`, `fromUnit`.
  - Tóm tắt: `{ added, removed, changed, matchesStandard }`.

**Lý do**: chuẩn cấu trúc yêu cầu logic nghiệp vụ ở backend; một chỗ tính cho cả hai app. Bản chụp làm so sánh không đổi khi quản lý sửa gói về sau (FR-003).

**Đã cân nhắc**: so sánh trên client trong `packages/core` — trùng logic với nguyên tắc "logic ở backend", và client phải tải hàng chuẩn riêng; lưu cờ thêm/bớt vào từng `order_items` — món bớt không còn dòng để gắn cờ.

## R3. Ảnh mẫu bày trí

**Hiện trạng**: ảnh tới nơi và ảnh báo cáo gửi base64 trong JSON (giới hạn body 3 MB, ảnh ≤ 1,5 MB), lưu bằng `PhotoStore` vào `UPLOAD_DIR`, phục vụ qua route có `@Roles` và `Cache-Control: private`.

**Quyết định**:
- Bảng `template_photos` (id, mẫu, thứ tự, tên file, kiểu `image/jpeg` hoặc `image/png`, kích thước).
- Tải lên: `POST /templates/:id/photos` nhận **thân nhị phân** (`Content-Type: image/jpeg` hoặc `image/png`), không bọc JSON. Controller tự đọc thân request và dừng giữ dữ liệu khi quá 3 MB (`photo-upload.ts`), không dùng bộ đọc `raw` của body-parser: lỗi quá cỡ của body-parser đi thẳng tới Express và trả HTML, không qua bộ lọc lỗi chung nên không có mã `PHOTO_TOO_LARGE`. Kiểm tra chữ ký file (JPEG `FF D8 FF … FF D9`, PNG `89 50 4E 47`), không tin `Content-Type`.
- **Giới hạn mỗi ảnh 3 MB** (spec ghi 10 MB, sửa lại): máy chủ không tạo ảnh thu nhỏ, nên ảnh gốc phải đủ nhẹ cho 4G. Trang quản lý báo lỗi ngay khi chọn file quá 3 MB và gợi ý chụp màn hình hoặc giảm cỡ ảnh.
- Lưu bằng `PhotoStore` (thêm đuôi theo kiểu ảnh), phục vụ `GET /template-photos/:id` cho ADMIN và COURIER, `Cache-Control: private, max-age=604800`.
- Xóa ảnh: `DELETE /templates/:id/photos/:photoId` xóa dòng và file. Sắp thứ tự: `PATCH /templates/:id` với `photoOrder: [id…]`.
- App hiện ảnh bằng `Image.memory(…, cacheWidth: …)` để giải mã nhỏ; không thêm thư viện ảnh.
- Trang quản lý chọn ảnh bằng `file_selector` đã có (dùng cho Excel); thêm `HttpApiClient.upload(path, bytes, contentType)` trong `packages/core`.

**Lý do**: dùng lại kho ảnh, kiểu phục vụ ảnh và kiểm quyền của Phase 5/6; thân nhị phân tránh phình 33% của base64 và không phải nâng giới hạn JSON chung.

**Đã cân nhắc**: tạo ảnh thu nhỏ bằng `sharp` — thêm thư viện gốc C cho một tính năng ít dùng (nguyên tắc VIII); thu nhỏ trên trang quản lý bằng canvas — cần thêm `package:web` và xử lý riêng cho web; nâng giới hạn JSON lên 15 MB cho cả máy chủ — mở rộng bề mặt tấn công.

## R4. Hướng dẫn bày trí

**Quyết định**: cột `ceremony_templates.steps` kiểu `text[]` (tối đa 20 phần tử, mỗi phần tử 1–300 ký tự sau khi bỏ khoảng trắng hai đầu, bỏ phần tử rỗng). Sửa qua `PATCH /templates/:id` với `steps`.

**Lý do**: các bước chỉ là chữ có thứ tự, không cần bảng riêng.

## R5. Thông báo công ty

**Quyết định**:
- Bảng `announcements` (tiêu đề, nội dung, người đăng, `created_at`, `edited_at`, `removed_at`) và `announcement_reads` (khóa chính `announcement_id + user_id`, `read_at`).
- Đăng: trong một transaction, tạo thông báo và gọi `NotificationsService.enqueue` cho **mọi nhân viên đang hoạt động** (vai trò COURIER, `isActive`), loại mới `ANNOUNCEMENT`, `data = { route: 'announcement/<id>', announcementId }`; `dispatch` sau khi commit. Sửa: chỉ cập nhật chữ và `edited_at`, không gửi. Gỡ: đặt `removed_at` (giữ dòng để lịch sử gửi còn tham chiếu), nhân viên không còn thấy.
- Nhân viên mới tạo sau vẫn thấy thông báo còn hiệu lực vì danh sách đọc thẳng từ `announcements`, không phụ thuộc dòng `notifications`.
- Dấu đã đọc theo tài khoản: `POST /me/announcements/:id/read` (gọi lại nhiều lần không lỗi). Đếm chưa đọc = thông báo còn hiệu lực chưa có dòng đọc của người đó.
- App: `PushService._route` nhận thêm `announcement/<uuid>`; `HomeShell` mở màn thông báo đó. Mở khi mất mạng thì đánh dấu đọc trên máy, gửi khi có mạng (hàng chờ nhỏ trong Hive, gửi lại không tạo trùng vì máy chủ bỏ qua dòng đã có).

**Lý do**: dùng lại hàng đợi và FCM của Phase 3 (đã chịu khởi động lại, token chết). Chủ dự án không cần quản lý xem ai đã đọc, nên không có API thống kê đọc.

**Đã cân nhắc**: tạo sẵn một dòng `notifications` cho mỗi nhân viên và lấy đó làm danh sách — nhân viên mới không thấy thông báo cũ, gỡ phải sửa nhiều bảng.

## R6. Tra cứu trên app nhân viên và mất mạng

**Quyết định**:
- Một API đọc `GET /me/catalog` trả về gói đang bán (kèm hàng chuẩn), mẫu đang dùng (kèm danh sách id ảnh và các bước) và thông tin công ty. Mẫu đã ngưng mở theo id riêng `GET /me/templates/:id` (cho FR-008: chi tiết đơn mở được mẫu đã ngưng).
- `GET /me/announcements` trả danh sách còn hiệu lực kèm `read` và `unreadCount`.
- Hai Hive box mới, mỗi tính năng một box (không import phần bên trong của nhau): `catalog_cache` (JSON danh mục, mẫu mở theo id, ảnh mẫu đã xem khóa `photo:<id>` giá trị `Uint8List`) và `announcements_cache` (JSON thông báo, hàng chờ đánh dấu đọc). Xóa khi đăng xuất (như `income_cache`).
- Ảnh lưu khi đã xem (mở màn mẫu thì tải và lưu các ảnh của mẫu đó). Không tải trước toàn bộ ảnh để tiết kiệm dữ liệu.
- Tìm không dấu: chuẩn hóa bỏ dấu tiếng Việt cả chuỗi tìm và tên (hàm nhỏ trong `packages/core`, dùng được cho trang quản lý sau này).

**Lý do**: một lần tải đủ cho tab Khác; bản lưu theo cùng kiểu `income_cache` của Phase 012.

## R7. Số điện thoại công ty

**Quyết định**: cột `company_settings.phone` (mặc định rỗng). Kiểm tra ở máy chủ: rỗng hoặc đúng `^0\d{9}$` sau khi bỏ khoảng trắng, dấu chấm, gạch ngang. Trả về cho quản lý (`GET/PUT /settings`) và nhân viên (trong `GET /me/catalog`).

## R8. Phân quyền

Mọi route sửa (`/packages`, `/templates`, `/templates/:id/photos`, `/announcements`, `/settings`) giữ `@Roles('ADMIN')`. Route đọc của nhân viên dưới `/me/...` dùng `@Roles('COURIER')`. Ảnh mẫu `GET /template-photos/:id` cho ADMIN và COURIER. Bảng `permission-matrix.e2e-spec.ts` thêm mọi route mới.

## R9. Ảnh hưởng tới phần đã có

- Phase 2 (tạo đơn, dán tin nhắn, nhập Excel): đổi nguồn hàng hóa sang gói (R1). Test của ba luồng này phải sửa theo.
- `CatalogSnapshot` của trang quản lý: gói có `items`; mẫu bỏ `items`, thêm `steps`, `photos`.
- Chi tiết đơn của nhân viên (`assigned_order_detail_screen.dart`) và của quản lý: khung Hàng hóa hiện nhãn so sánh.
- Theo bài học Phase 011 (memory "test đọc JSON thật"): mỗi response đổi dạng phải có test `fromJson` trên JSON đúng như máy chủ trả, và mở màn thật trước khi báo xong.
