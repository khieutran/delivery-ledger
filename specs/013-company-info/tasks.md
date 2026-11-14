---
description: "Danh sách task Phase 9: tra cứu gói, mẫu bày trí, công ty và thông báo công ty"
---

# Tasks: Tra cứu gói, mẫu bày trí, công ty và thông báo công ty

**Input**: `specs/013-company-info/`, gồm spec.md, plan.md, research.md, data-model.md, contracts/, quickstart.md và bản mẫu `mock/tra-cuu.html`.

**Tests**: Bắt buộc theo nguyên tắc II (TDD).
- Mỗi task test đứng trước task code của nó và phải thấy đỏ đúng lý do rồi mới viết code.
- Test `fromJson` dán đúng JSON trong `contracts/api.md`, theo bài học Phase 011.
- Chạy e2e riêng lẻ thì bật test DB bằng `bt.sh up` trước.
- Test có ngày giờ chạy thử với `TZ=UTC`.

**Organization**: Chia theo user story.
- MVP: US1 (hàng chuẩn gói và so sánh, P1), US2 (mẫu bày trí, P1), US3 (thông báo, P1).
- Sau đó: US4 (tra cứu gói và mẫu, P2), US5 (công ty, P3).

## Format: `[ID] [P?] [Story] Description`

---

## Phase 1: Setup

- [X] T001 Kiểm tra trước khi sửa, ghi kết quả vào `specs/013-company-info/verification.md`:
  - nhánh `013-company-info` nằm trên `main` đã có Phase 012 (PR #10);
  - chạy `make up`;
  - `make check` đạt trên nhánh.

---

## Phase 2: Foundational

**Purpose**:
- Migration chung cho mọi user story.
- Hàm bỏ dấu và hàm tải ảnh lên trong `packages/core`.

### Tests ⚠️

- [X] T002 [P] Test e2e `backend/test/info-schema.e2e-spec.ts` kiểm tra lược đồ sau migration:
  - Có các bảng `package_items`, `template_photos`, `announcements`, `announcement_reads`.
  - Có các cột `ceremony_templates.steps` (mặc định rỗng), `orders.standard_items` (cho phép rỗng), `company_settings.phone` (mặc định `''`).
  - Enum `notification_kind` có `ANNOUNCEMENT`.
  - Bảng `template_items` **vẫn còn** ở bước này (xóa ở T015, cùng lúc sửa seed và test cũ, để `make check` không đỏ giữa chừng).
  - Khóa chính `(announcement_id, user_id)` chặn dòng đọc trùng.
  - Xóa mẫu thì `template_photos` xóa theo; xóa gói thì `package_items` xóa theo.
- [X] T003 [P] Test `packages/core/test/text/fold_vietnamese_test.dart`: "Cúng xe mới" → "cung xe moi", "ĐẦY THÁNG" → "day thang", chuỗi rỗng, khoảng trắng thừa.
- [X] T004 [P] Test `packages/core/test/network/api_client_upload_test.dart` cho `HttpApiClient.upload(path, bytes, contentType, token)` (dùng `MockClient`):
  - gửi đúng thân nhị phân, header `Content-Type` và `Authorization`;
  - trả JSON khi 201;
  - lỗi 400/409/413 ném `ApiException` với `code` từ máy chủ.

### Implementation

- [X] T005 Thêm phần mới của lược đồ trong `backend/prisma/schema.prisma` và migration `backend/prisma/migrations/<ts>_013_company_info/migration.sql`, theo `data-model.md`: các bảng mới, các cột mới, enum mới. **Chưa xóa** `template_items`. Sinh lại client Prisma; T002 xanh.
- [X] T006 [P] Viết `packages/core/lib/src/text/fold_vietnamese.dart` và export trong `packages/core/lib/so_giao_hang_core.dart`; T003 xanh.
- [X] T007 [P] Viết `HttpApiClient.upload` trong `packages/core/lib/src/network/api_client.dart`; T004 xanh.

**Checkpoint**: lược đồ mới chạy được; `make check` vẫn xanh vì chưa đụng `template_items`.

---

## Phase 3: User Story 1 - Hàng chuẩn của gói và phần thêm, bớt của từng đơn (Priority: P1) 🎯 MVP

**Goal**:
- Gói có hàng chuẩn; tạo đơn điền hàng từ gói.
- Máy chủ chụp hàng chuẩn và trả nhãn so sánh.
- Trang quản lý và app nhân viên hiện nhãn thêm, bớt, đổi.

**Independent Test**: kịch bản kiểm thử độc lập của US1 trong spec (Gói 1: Trái cây 2 mâm "đổi từ 1", Xôi gấc "thêm", Hoa cúng "bớt").

### Tests ⚠️

- [X] T008 [P] [US1] Unit test `backend/src/orders/item-diff.spec.ts`:
  - đúng chuẩn;
  - từng loại thêm, bớt, đổi số lượng, đổi đơn vị;
  - tên khác hoa thường hoặc thừa khoảng trắng vẫn khớp; tên khác dấu ("Hoa"/"Họa") không khớp;
  - tên trùng trong cùng danh sách;
  - chuẩn rỗng; `standard = null` trả `null`;
  - tóm tắt `added`/`removed`/`changed`/`matchesStandard`; món bớt theo thứ tự chuẩn.
- [X] T009 [P] [US1] Sửa `backend/test/catalog.e2e-spec.ts`:
  - `POST`/`PATCH /packages` nhận và trả `items` đúng thứ tự;
  - 41 món, số lượng 0 hoặc 1000, tên rỗng đều trả 400;
  - `POST`/`PATCH /templates` có `items` trả 400 `ITEMS_MOVED`;
  - `GET /templates` không còn `items`;
  - bảng `template_items` không còn (kiểm trong `backend/test/info-schema.e2e-spec.ts`).
- [X] T010 [P] [US1] Test e2e `backend/test/order-standard-items.e2e-spec.ts`. Chụp hàng chuẩn:
  - tạo đơn có gói thì `standard_items` đúng hàng chuẩn lúc tạo; nhập Excel qua `POST /orders/import` cũng vậy;
  - sửa hàng chuẩn của gói sau đó thì đơn không đổi;
  - `PATCH` đổi gói thì chụp lại; bỏ gói thì `itemDiff = null`.

  Response:
  - `GET /orders/:id` và response tạo/sửa có `items[].change` và `itemDiff` đúng mẫu trong `contracts/api.md`;
  - `itemDiff` có `standardPackageName`, `standardPriceVnd` và `standardItems` (bản chụp, theo thứ tự chuẩn), kể cả khi gói đã ngưng;
  - `GET /me/orders` và `GET /me/orders/:id` của nhân viên cũng có;
  - đơn tạo trước migration (`standard_items` rỗng) có `itemDiff = null`;
  - `GET /orders` (danh sách) không có `itemDiff`.
- [X] T011 [P] [US1] Test dữ liệu của trang quản lý:
  - `apps/admin/test/features/catalog/data/catalog_repository_test.dart`: gói đọc `items` từ JSON thật; mẫu không còn `items`.
  - `apps/admin/test/features/orders/data/order_input_test.dart`: `draftToInput` lấy `items` từ hàng chuẩn của gói có tên trong file; gói không có trong danh mục thì `items` rỗng; mẫu không còn ảnh hưởng.
  - `apps/admin/test/features/orders/data/order_models_test.dart`: đọc `change`, `fromQuantity`, `fromUnit`, `itemDiff` từ JSON thật; thiếu `itemDiff` (danh sách) không lỗi.
- [X] T012 [P] [US1] Test widget của trang quản lý:
  - `package_dialog_test.dart`: thêm, xóa, đổi thứ tự món bằng kéo thả; tối đa 40.
  - `template_dialog_test.dart`: không còn bảng hàng; có dòng "Danh sách hàng hóa của mẫu đã chuyển sang hàng chuẩn của gói".
  - Các màn mới hoặc sửa của trang quản lý không tràn ở cửa sổ 1280×800.
  - `order_form_page_test.dart`:
    - chọn gói thì điền hàng chuẩn; đã sửa hàng thì hỏi "Thay hàng hóa?" trước khi thay; chọn mẫu không đổi hàng;
    - dán tin nhắn có tên gói thì điền hàng của gói;
    - sửa đơn đã lưu thì hiện nhãn thêm, bớt, đổi; có nút "Về đúng chuẩn gói".
- [X] T013 [P] [US1] Test app nhân viên:
  - `apps/mobile/test/features/assigned_orders/data/courier_order_test.dart`: đọc `change`/`fromQuantity`/`fromUnit`/`itemDiff` (gồm `standardItems`, `standardPriceVnd`) từ JSON thật; `itemDiff = null` không lỗi.
  - `assigned_order_detail_screen_test.dart`:
    - nhãn `items-diff-summary` ghi "Gói 1 · thêm 1, bớt 1, đổi 1" hoặc "Đúng chuẩn Gói 2 · 6 món";
    - món thêm có nhãn "thêm", món đổi có "đổi từ 1", món bớt `order-item-removed-0` gạch ngang;
    - đơn cũ không có nhãn;
    - màn 320 điểm, chữ 1,5 lần không tràn.

### Implementation

- [X] T014 [US1] Viết `backend/src/orders/item-diff.ts`; T008 xanh.
- [X] T015 [US1] Hàng chuẩn và bỏ hàng của mẫu ở backend; T009 xanh:
  - `backend/src/catalog/dto/catalog.dto.ts`: `items` của gói; mẫu nhận `items` thì báo `ITEMS_MOVED`.
  - `packages.service.ts`: hàng chuẩn, thay cả danh sách trong transaction.
  - `templates.service.ts`: bỏ `items`.
  - Migration thứ hai `backend/prisma/migrations/<ts>_013_drop_template_items/migration.sql` xóa bảng `template_items`; bỏ model `TemplateItem` khỏi `schema.prisma`.
  - `backend/src/seed/seed.ts`: bỏ phần tạo hàng cho mẫu (`SAMPLE_TEMPLATES` chỉ còn tên); làm cùng T017.
  - Sửa các test backend cũ còn tạo `template_items`.
- [X] T016 [US1] Chụp hàng chuẩn và trả nhãn so sánh; T010 xanh:
  - `backend/src/orders/order-writer.ts`: chụp `standard_items` từ `package_items` trong transaction tạo đơn.
  - `orders.service.ts`: chụp lại khi đổi gói; trả `items[].change` và `itemDiff` ở chi tiết, tạo, sửa.
  - `backend/src/courier-orders/courier-orders.service.ts`: trả `itemDiff`.
- [X] T017 [P] [US1] Seed `backend/src/seed/…`: hàng chuẩn giả cho các gói giả (3–6 món mỗi gói, tên đồ cúng chung chung).
- [X] T018 [US1] Trang quản lý, phần danh mục; T011 (phần danh mục) và T012 (dialog) xanh:
  - `apps/admin/lib/features/catalog/data/catalog_repository.dart`: `CatalogPackage.items`; mẫu bỏ `items`.
  - `presentation/widgets/package_dialog.dart`: bảng hàng chuẩn.
  - `template_dialog.dart`: bỏ bảng hàng, thêm dòng báo.
  - Sửa test hiện có `apps/admin/test/features/catalog/presentation/screens/catalog_page_test.dart` (mẫu không còn hàng; gói có hàng chuẩn).
- [X] T019 [US1] Trang quản lý, phần đơn: `apps/admin/lib/features/orders/data/order_input.dart` (hàng từ gói), `order_models.dart` (`itemDiff`) và `presentation/screens/order_form_page.dart` (chọn gói điền hàng, nhãn so sánh, "Về đúng chuẩn gói"); sửa test hiện có `apps/admin/test/features/orders/presentation/screens/import_page_test.dart` (hàng hóa lấy theo gói trong file); T011, T012 xanh.
- [X] T020 [US1] App nhân viên: `apps/mobile/lib/features/assigned_orders/data/courier_order.dart` và `presentation/screens/assigned_order_detail_screen.dart` (tóm tắt, nhãn, món bớt cuối khung); T013 xanh.
- [X] T021 [US1] Chạy quickstart mục 1 trên trang quản lý bản release và máy ảo; ghi `verification.md`.

**Checkpoint**: US1 chạy độc lập; quản lý và nhân viên thấy đúng phần thêm, bớt, đổi.

---

## Phase 4: User Story 2 - Xem mẫu bày trí của đơn ngay tại nơi giao (Priority: P1)

**Goal**:
- Quản lý tải ảnh và nhập các bước cho mẫu.
- Nhân viên mở mẫu từ chi tiết đơn, xem ảnh và các bước, kể cả khi mất mạng.

**Independent Test**: kịch bản kiểm thử độc lập của US2 trong spec.

### Tests ⚠️

- [X] T022 [P] [US2] Test e2e `backend/test/template-photos.e2e-spec.ts`. Tải ảnh lên:
  - JPEG và PNG thân nhị phân trả 201;
  - chữ ký file không khớp `Content-Type` hoặc file rỗng trả 400 `PHOTO_INVALID`;
  - 3 MB + 1 byte trả 413 `PHOTO_TOO_LARGE`;
  - ảnh thứ 7 trả 409 `PHOTO_LIMIT`;
  - mẫu không có trả 404.

  Xem, xóa, sắp thứ tự:
  - `GET /template-photos/:id` cho quản lý và nhân viên trả đúng byte và `Content-Type`;
  - `DELETE` xóa dòng và file trong `UPLOAD_DIR`;
  - `PATCH /templates/:id` với `photoOrder` đổi thứ tự; thiếu hoặc lạ id trả 400;
  - `steps`: tối đa 20, mỗi bước 1–300 ký tự, bước rỗng bị bỏ.
- [X] T023 [P] [US2] Test e2e `backend/test/courier-catalog.e2e-spec.ts` (phần mẫu): `GET /me/templates/:id` trả `name`, `steps`, `photoIds` đúng thứ tự, `isActive`, kể cả mẫu đã ngưng; id lạ trả 404.
- [X] T024 [P] [US2] Thêm vào `backend/test/permission-matrix.e2e-spec.ts`: `POST`/`DELETE` ảnh mẫu, `GET /me/templates/:id`, `GET /template-photos/:id` theo bảng ở `contracts/api.md`.
- [X] T025 [P] [US2] Test trang quản lý:
  - `catalog_repository_test.dart`: đọc `steps` và `photos` từ JSON thật; `uploadPhoto` gọi `upload` đúng kiểu.
  - `template_photos_panel_test.dart`: hiện "Ảnh mẫu (N/6)"; chọn file quá 3 MB báo lỗi, không gửi; đủ 6 ảnh thì tắt nút thêm; xóa ảnh phải hỏi lại; đổi thứ tự.
  - `template_dialog_test.dart`: các bước thêm, xóa, đổi thứ tự (kéo thả), đếm "N/20 bước"; không tràn ở 1280×800.
- [X] T026 [P] [US2] Test app nhân viên:
  - `apps/mobile/test/features/catalog/data/catalog_models_test.dart`: `TemplateInfo.fromJson` đúng JSON thật.
  - `catalog_cache_test.dart`: lưu, đọc `template:<id>` và `photo:<id>` (`Uint8List`); xóa hết khi đăng xuất.
  - `presentation/screens/template_screen_test.dart`:
    - ảnh `template-gallery` có "1/3", ảnh nhỏ, bấm ảnh mở toàn màn hình;
    - các bước đánh số `template-steps`; không có gì thì ghi "Chưa có ảnh hay hướng dẫn cho mẫu này";
    - mất mạng có bản lưu thì hiện dòng `info-offline`; ảnh chưa lưu hiện "Ảnh chưa tải";
    - màn 320 điểm, chữ 1,5 lần không tràn.
  - `assigned_order_detail_screen_test.dart`: dòng `order-template` mở màn mẫu, kể cả mẫu đã ngưng; đơn không có mẫu thì không có dòng.

### Implementation

- [X] T027 [US2] Backend, phần ảnh và các bước mẫu; T022–T024 (phần mẫu) xanh:
  - Đọc thân ảnh trong controller, giới hạn 3 MB (`backend/src/catalog/photo-upload.ts`, xem research R3); `main.ts` chỉ thêm `DELETE` vào CORS.
  - `PhotoStore` lưu theo đuôi file.
  - `backend/src/catalog/template-photos.controller.ts` cùng phần ảnh trong `templates.service.ts`.
  - `steps` và `photoOrder` trong `catalog.dto.ts`.
  - `backend/src/catalog/courier-catalog.controller.ts` với `GET /me/templates/:id`.
  - Đăng ký trong `catalog.module.ts`.
  - Đơn của nhân viên (`courier-order.dto.ts`) có thêm `packageId`, `templateId` để mở nhanh gói và mẫu (bổ sung khi làm, analyze chưa thấy).
- [X] T028 [US2] Trang quản lý: `apps/admin/lib/features/catalog/data/catalog_repository.dart` (steps, ảnh, upload, xóa, sắp thứ tự), `presentation/widgets/template_photos_panel.dart` (chọn ảnh bằng `file_selector`), `template_dialog.dart` (các bước); T025 xanh.
- [X] T029 [US2] App nhân viên; T026 xanh:
  - `apps/mobile/lib/features/catalog/data/catalog_models.dart`, `catalog_repository.dart`, `catalog_cache.dart`.
  - `presentation/screens/template_screen.dart`.
  - `apps/mobile/lib/main.dart`: mở box `catalog_cache`; đăng xuất thì xóa.
  - Dòng `order-template` trong `assigned_order_detail_screen.dart`.
- [X] T030 [US2] Chạy quickstart mục 2 (cả tắt mạng). Đo thời gian từ lúc chạm "Mẫu bày trí" tới lúc ảnh đầu hiện khi có mạng (SC-002, ≤ 2 giây, quay màn hình để đếm khung). Ghi `verification.md`.

**Checkpoint**: nhân viên xem được mẫu của đơn, kể cả khi mất mạng.

---

## Phase 5: User Story 3 - Thông báo công ty (Priority: P1)

**Goal**:
- Quản lý đăng, sửa, gỡ thông báo.
- Nhân viên nhận thông báo đẩy, thấy số chưa đọc, đọc và đánh dấu đã đọc theo tài khoản, kể cả khi mất mạng.

**Independent Test**: kịch bản kiểm thử độc lập của US3 trong spec.

### Tests ⚠️

- [ ] T031 [P] [US3] Unit test `backend/src/notifications/messages.spec.ts`: tin `ANNOUNCEMENT` có tiêu đề "Thông báo mới", nội dung là tiêu đề thông báo, `data.route = announcement/<id>`.
- [ ] T032 [P] [US3] Test e2e `backend/test/announcements.e2e-spec.ts`. Phía quản lý:
  - `POST` kiểm tra tiêu đề 1–120 ký tự, nội dung 1–2 000 ký tự;
  - `POST` tạo một dòng `notifications` loại `ANNOUNCEMENT` cho mỗi nhân viên đang hoạt động; tài khoản bị khóa và quản lý không nhận;
  - `PATCH` đặt `editedAt`, không tạo thông báo đẩy mới;
  - `DELETE` gỡ, nhân viên không còn thấy; gỡ lần hai trả 404;
  - `GET /announcements` mới nhất trước, không có thông báo đã gỡ.

  Phía nhân viên:
  - `GET /me/announcements` có `read`, `unreadCount`;
  - nhân viên tạo sau vẫn thấy thông báo cũ, chưa đọc;
  - `POST /me/announcements/:id/read` gọi lặp vẫn 204, đọc trên một máy thì máy khác cũng thấy đã đọc;
  - đánh dấu đọc thông báo đã gỡ trả 404.
- [ ] T033 [P] [US3] Thêm các route thông báo vào `backend/test/permission-matrix.e2e-spec.ts`.
- [ ] T034 [P] [US3] Test trang quản lý:
  - `apps/admin/test/features/announcements/data/announcements_repository_test.dart`: JSON thật.
  - `presentation/screens/announcements_page_test.dart`:
    - đếm "N/120" và "N/2000"; thiếu tiêu đề hoặc nội dung thì không gửi;
    - đăng xong thông báo hiện trong danh sách;
    - Sửa hiện "sửa <ngày>"; Gỡ phải hỏi lại;
    - không tràn ở 1280×800.
  - Thanh trái `admin_shell` có mục Thông báo.
- [ ] T035 [P] [US3] Test dữ liệu và controller thông báo trên app nhân viên:
  - `apps/mobile/test/features/announcements/data/announcement_models_test.dart`: JSON thật.
  - `announcements_cache_test.dart`: danh sách và `readQueue`; xóa khi đăng xuất.
  - `presentation/controllers/announcements_controller_test.dart`:
    - đếm chưa đọc;
    - mở khi mất mạng thì số giảm ngay và xếp vào `readQueue`;
    - có mạng thì gửi `readQueue`, gửi lại không lỗi;
    - thông báo bị gỡ biến mất sau lần tải kế.
- [ ] T036 [P] [US3] Test giao diện và điều hướng thông báo trên app nhân viên:
  - `announcements_screen_test.dart` và `announcement_screen_test.dart`: chấm chưa đọc, ngày giờ Việt Nam, "đã sửa", màn đọc đủ nội dung; màn 320 điểm, chữ 1,5 lần.
  - `more_page_test.dart`: có `more-announcements`, `more-unread`.
  - `apps/mobile/test/app/home_shell_test.dart`: `tab-more-unread`; route `announcement/<id>` mở thẳng màn đọc.
  - `apps/mobile/test/features/push/push_service_test.dart`: nhận `announcement/<uuid>`, bỏ route lạ.

### Implementation

- [ ] T037 [US3] Backend; T031–T033 xanh:
  - module `backend/src/announcements/` gồm controller quản lý, controller nhân viên, service, `dto/announcement.dto.ts`;
  - tin `ANNOUNCEMENT` trong `backend/src/notifications/messages.ts`;
  - đăng ký trong `backend/src/app.module.ts`.
- [ ] T038 [US3] Trang quản lý: `apps/admin/lib/features/announcements/data/announcements_repository.dart`, `presentation/screens/announcements_page.dart` và mục mới trong `apps/admin/lib/app/admin_shell.dart`; T034 xanh.
- [ ] T039 [US3] App nhân viên; T035, T036 xanh:
  - Tính năng `apps/mobile/lib/features/announcements/` (models, repository, cache, controller, hai màn).
  - `features/more/presentation/screens/more_page.dart`: mục Thông báo.
  - `apps/mobile/lib/app/home_shell.dart`: số chưa đọc trên tab Khác, mở `announcement/<id>`.
  - `features/push/push_service.dart`: route mới.
  - `apps/mobile/lib/main.dart`: box `announcements_cache`, tải lại khi mở app và khi nhận thông báo đẩy.
- [ ] T040 [US3] Chạy quickstart mục 3 (thông báo đẩy thật trên máy ảo, đọc khi mất mạng). Ghi giờ bấm Đăng và giờ thông báo tới máy (SC-004, ≤ 1 phút). Ghi `verification.md`.

**Checkpoint**: MVP đủ (US1–US3).

---

## Phase 6: User Story 4 - Tra cứu gói và mẫu bày trí (Priority: P2)

**Goal**: Tab Khác có mục Gói và mẫu (tìm không dấu); chi tiết đơn mở được màn gói.

**Independent Test**: kịch bản kiểm thử độc lập của US4 trong spec. Cần lớp dữ liệu `catalog` của US2.

### Tests ⚠️

- [ ] T041 [P] [US4] Bổ sung `backend/test/courier-catalog.e2e-spec.ts` cho `GET /me/catalog`:
  - chỉ gói đang bán theo `sortOrder`, kèm `items`;
  - chỉ mẫu đang dùng theo tên, kèm `steps` và `photoIds`;
  - có khối `company`;
  - quản lý 403 (thêm vào `permission-matrix.e2e-spec.ts`).
- [ ] T042 [P] [US4] Test app nhân viên:
  - `catalog_models_test.dart`: `CatalogInfo.fromJson` đúng JSON thật.
  - `presentation/controllers/catalog_controller_test.dart`: tải, mất mạng dùng bản lưu kèm giờ, chưa có bản lưu thì báo lỗi.
  - `catalog_screen_test.dart`:
    - hai tab con `catalog-packages`, `catalog-templates` có số lượng;
    - `catalog-search` gõ "xe" chỉ còn mẫu có "xe"; không có kết quả thì ghi câu báo;
    - màn 320 điểm, chữ 1,5 lần.
  - `package_screen_test.dart`: tên, giá, "N món chuẩn", `package-items`.
  - `more_page_test.dart`: `more-catalog`.
  - `assigned_order_detail_screen_test.dart`:
    - `order-package` mở màn gói với hàng chuẩn **đã chụp trong đơn** (dòng phụ "Hàng chuẩn lúc tạo đơn"), kể cả khi gói đã ngưng;
    - đơn cũ (`itemDiff = null`) có gói đang bán thì mở màn gói từ danh mục; gói đã ngưng thì dòng không có mũi tên, không bấm được.

### Implementation

- [ ] T043 [US4] Backend: `GET /me/catalog` trong `backend/src/catalog/courier-catalog.controller.ts`; T041 xanh.
- [ ] T044 [US4] App nhân viên; T042 xanh:
  - `apps/mobile/lib/features/catalog/presentation/controllers/catalog_controller.dart`;
  - `screens/catalog_screen.dart` (dùng `foldVietnamese`) và `package_screen.dart` (nhận hàng chuẩn từ danh mục hoặc từ `itemDiff` của đơn);
  - mục Gói và mẫu trong `more_page.dart`;
  - dòng `order-package` trong chi tiết đơn.
- [ ] T045 [US4] Chạy quickstart mục 4 (phần gói và mẫu); ghi `verification.md`.

---

## Phase 7: User Story 5 - Thông tin công ty (Priority: P3)

**Goal**:
- Quản lý nhập số điện thoại công ty.
- Nhân viên xem tên, địa chỉ, số điện thoại; bấm để gọi hoặc mở chỉ đường.

**Independent Test**: kịch bản kiểm thử độc lập của US5 trong spec. Cần `GET /me/catalog` của US4.

### Tests ⚠️

- [ ] T046 [P] [US5] Bổ sung `backend/test/settings.e2e-spec.ts` (đã có):
  - `phone` rỗng thì hợp lệ;
  - "0900.000-100" lưu thành "0900000100";
  - "12345" trả 400 với `field: "phone"`;
  - `GET /me/catalog` trả đúng `company.phone`.
- [ ] T047 [P] [US5] Bổ sung `apps/admin/test/features/settings/presentation/settings_page_test.dart` (đã có): ô Số điện thoại, lỗi máy chủ hiện ngay dưới ô, lưu đúng.
- [ ] T048 [P] [US5] Test app nhân viên:
  - `apps/mobile/test/features/catalog/presentation/screens/company_screen_test.dart`:
    - ba dòng thông tin;
    - `company-call` mở `tel:0900000100`, `company-directions` mở link Google Maps (dùng launcher giả);
    - chưa có số thì ghi "Chưa có" và nút Gọi tắt;
    - màn 320 điểm, chữ 1,5 lần.
  - `more_page_test.dart`: `more-company`.

### Implementation

- [ ] T049 [US5] Backend: `phone` trong `backend/src/settings/` (dto, service); số giả trong seed; T046 xanh.
- [ ] T050 [US5] Trang quản lý: `apps/admin/lib/features/settings/data/settings_repository.dart` và `presentation/screens/settings_page.dart` thêm ô số điện thoại; T047 xanh.
- [ ] T051 [US5] App nhân viên: `apps/mobile/lib/features/catalog/presentation/screens/company_screen.dart` và mục Công ty trong `more_page.dart`; T048 xanh.
- [ ] T052 [US5] Chạy quickstart mục 4 (phần công ty); ghi `verification.md`.

---

## Phase 8: Polish & Cross-Cutting

- [ ] T053 [P] Rà toàn bộ:
  - chạy test backend, trang quản lý, app nhân viên với `TZ=UTC`;
  - `grep` không có tên, logo, số điện thoại thật trong seed, test, ảnh mẫu;
  - test cũ còn tham chiếu `template_items` hoặc `items` của mẫu đã sửa hết.
- [ ] T054 [P] Cập nhật tài liệu:
  - `README.md`: hàng chuẩn của gói, mẫu bày trí có ảnh và các bước, tab Khác có Thông báo, Gói và mẫu, Công ty, mục Thông báo ở trang quản lý;
  - `docs/master-plan.md`: Phase 9 xong, ghi việc đổi nguồn hàng hóa sang gói.
- [ ] T055 Hoàn tất:
  - `make check` đạt 6 phần;
  - đi hết quickstart;
  - hoàn thiện `specs/013-company-info/verification.md`: SC-001…SC-006, ảnh trong `screens/`, đối chiếu bản mẫu.
  - Nêu rõ giao diện bị bỏ hoặc đổi: bảng hàng hóa trong hộp sửa mẫu; chọn mẫu không còn điền hàng hóa vào đơn.

---

## Dependencies & Execution Order

- **Setup (T001)** → **Foundational (T002–T007)**: chặn mọi user story vì migration thêm các bảng, cột mới.
- **US1 (T008–T021)**: chỉ cần phần Foundational. US1 xóa `template_items` (migration thứ hai, T015) và sửa seed cùng test cũ, nên làm trước các story khác.
- **US2 (T022–T030)**: cần Foundational (`upload`). Làm sau US1 vì cùng sửa `templates.service.ts`, `template_dialog.dart`, chi tiết đơn.
- **US3 (T031–T040)**: chỉ cần Foundational; làm song song với US1, US2 được (khác file, trừ `main.dart` và `more_page.dart`, sửa lần lượt).
- **US4 (T041–T045)**: cần lớp dữ liệu `catalog` và `courier-catalog.controller.ts` của US2.
- **US5 (T046–T052)**: cần `GET /me/catalog` và `catalog_controller` của US4.
- **Polish (T053–T055)**: sau khi các story cần giao đã xong.

Trong mỗi story: test → thấy đỏ → code → xanh → kiểm chứng trên máy thật.

## Parallel Example

```text
# US1, sau khi Foundational xong, viết test cùng lúc:
T008 item-diff.spec.ts | T009 catalog.e2e | T010 order-standard-items.e2e | T011 test dữ liệu admin | T012 test widget admin | T013 test app

# US3 chạy song song với US1/US2 (người hoặc phiên khác):
T031 messages.spec | T032 announcements.e2e | T033 permission matrix | T034 admin | T035–T036 app
```

## Implementation Strategy

- **MVP**: Setup → Foundational → US1 → US2 → US3, kiểm chứng từng story trên máy ảo và trang quản lý; dừng báo chủ dự án.
- **Tiếp theo**: US4, US5, rồi Polish.
- **Commit**:
  - mỗi story một hoặc vài commit, có `make check` trước mỗi commit;
  - push và mở PR khi chủ dự án đồng ý.
