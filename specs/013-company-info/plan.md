# Implementation Plan: Tra cứu gói, mẫu bày trí, công ty và thông báo công ty

**Branch**: `013-company-info` | **Date**: 2026-11-14 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/013-company-info/spec.md`; bản mẫu đã duyệt `specs/013-company-info/mock/tra-cuu.html`.

## Summary

Phase 9 gồm ba phần:
- **Hàng hóa lấy từ gói.** Gói có hàng chuẩn, đơn điền sẵn từ đó rồi thêm, bớt được. Máy chủ chụp lại hàng chuẩn lúc tạo đơn và tính sẵn nhãn thêm, bớt, đổi cho app nhân viên và trang quản lý.
- **Mẫu bày trí chỉ còn cách bày:** tối đa 6 ảnh (JPEG/PNG, ≤ 3 MB) và các bước hướng dẫn. Bảng `template_items` bị xóa.
- **Tra cứu và thông báo trên app nhân viên.** Tab Khác thêm ba mục: Thông báo (thông báo đẩy, dấu chưa đọc theo tài khoản), Gói và mẫu (tìm không dấu), Công ty (gọi, chỉ đường). Mọi màn mới xem được khi mất mạng nhờ bản lưu Hive. Quản lý đăng, sửa, gỡ thông báo; Cài đặt có thêm số điện thoại.

Quyết định chi tiết ở [research.md](./research.md).

## Technical Context

- **Language/Version**:
  - App nhân viên, trang quản lý, `packages/core`: Dart 3, Flutter 3.38.10.
  - Backend: TypeScript, NestJS, Prisma 7.10.
- **Primary Dependencies**:
  - Dùng thư viện đã có: Hive (bản lưu), `file_selector` (trang quản lý chọn ảnh), `url_launcher` (gọi, chỉ đường), FCM qua `NotificationsService`, `PhotoStore`.
  - **Không thêm thư viện mới.**
- **Storage**:
  - PostgreSQL, hai migration: bảng mới `package_items`, `template_photos`, `announcements`, `announcement_reads`; cột mới `ceremony_templates.steps`, `orders.standard_items`, `company_settings.phone`; enum `notification_kind` thêm `ANNOUNCEMENT`; xóa bảng `template_items`.
  - Ảnh mẫu lưu trong `UPLOAD_DIR`.
  - Hai Hive box mới trên app nhân viên: `catalog_cache` và `announcements_cache`.
- **Testing**: Jest (unit `item-diff`, e2e API, bảng phân quyền); `flutter test` cho app nhân viên, trang quản lý và core; máy ảo Android cùng trang quản lý bản release theo quickstart.
- **Target Platform**: Android (app nhân viên), Flutter Web (trang quản lý), máy chủ Docker.
- **Project Type**: mobile-app + web-app + API.
- **Performance Goals**:
  - `GET /me/catalog` dưới 300 ms với khoảng 10 gói, 10 mẫu.
  - Ảnh đầu tiên của mẫu hiện trong 2 giây khi có mạng (SC-002).
  - Thông báo đẩy tới máy trong 1 phút (SC-004).
- **Constraints**:
  - Phân quyền ở backend (IV).
  - Chịu mất mạng bằng bản lưu và hàng chờ đánh dấu đọc (V).
  - Dữ liệu giả, không logo (VI).
  - Ảnh tải lên bằng thân nhị phân, không nâng giới hạn JSON 3 MB chung.
- **Scale/Scope**: 1 quản lý, vài nhân viên; 4 bảng mới, 3 cột mới.
  - App nhân viên: 6 màn mới, 2 màn sửa.
  - Trang quản lý: 1 mục mới, 3 màn sửa.

## Constitution Check

| Nguyên tắc | Đánh giá |
|---|---|
| I. Đặc tả trước | Spec và bản mẫu đã duyệt (2026-11-14); tasks → analyze → chờ duyệt mới code. Đạt |
| II. Test trước | tasks đặt test (unit so sánh hàng, e2e từng API, `fromJson` trên JSON thật, widget) trước code, thấy đỏ trước. Đạt |
| III. Tiền do server tính | Không đổi tiền. Giá gói vẫn do quản lý nhập; so sánh hàng tính ở máy chủ. Đạt |
| IV. Phân quyền ở backend | Route sửa `@Roles('ADMIN')`, route đọc `/me/...` `@Roles('COURIER')`, ảnh mẫu cho cả hai; bảng phân quyền thêm mọi route mới. Đạt |
| V. Chịu được mất mạng | Bản lưu `catalog_cache` (danh mục, mẫu, ảnh đã xem) và `announcements_cache` (thông báo, hàng chờ đánh dấu đọc). Đạt |
| VI. Trung tính, không bí mật | Tên công ty, số điện thoại là cấu hình; seed và ảnh đều giả. Đạt |
| VII. Riêng tư vị trí | Không thu vị trí. Không áp dụng |
| VIII. Đơn giản, lát dọc | Không thêm thư viện. Không tạo ảnh thu nhỏ ở máy chủ, thay bằng giới hạn 3 MB (R3). Mỗi user story là một lát dọc API → app/web. Đạt |
| IX. Cấu trúc nhất quán | File mới theo `docs/structure-standard.md` (bên dưới). App nhân viên thêm tính năng `catalog` và `announcements`. Logic so sánh nằm ở backend, không ở app. Đạt |

Không có vi phạm cần ghi ở Complexity Tracking.

**Kiểm lại sau thiết kế**: data-model và contracts giữ đúng các điểm trên. Ngoại lệ duy nhất so với spec là giới hạn ảnh 3 MB thay vì 10 MB, đã sửa trong spec (FR-006 và mục Edge Cases), lý do ở R3.

## Project Structure

### Documentation (this feature)

```text
specs/013-company-info/
├── spec.md
├── plan.md              # file này
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   ├── api.md
│   └── ui.md
├── mock/tra-cuu.html    # bản mẫu đã duyệt
├── checklists/requirements.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
backend/
├── prisma/schema.prisma + migrations/<ts>_013_company_info/   # bảng, cột, enum mới
│                        + migrations/<ts>_013_drop_template_items/ # xóa template_items (US1, cùng seed và test cũ)
├── src/main.ts                                  # SỬA: bộ đọc thân raw cho image/jpeg, image/png (3 MB)
├── src/catalog/
│   ├── dto/catalog.dto.ts                       # SỬA: items của gói, steps/photoOrder của mẫu, ITEMS_MOVED
│   ├── packages.service.ts                      # SỬA: hàng chuẩn
│   ├── templates.service.ts                     # SỬA: bỏ items, thêm steps, ảnh
│   ├── template-photos.controller.ts            # MỚI: POST/DELETE ảnh (ADMIN), GET ảnh (ADMIN, COURIER)
│   ├── courier-catalog.controller.ts            # MỚI: GET /me/catalog, /me/templates/:id (COURIER)
│   └── catalog.module.ts                        # SỬA
├── src/orders/
│   ├── item-diff.ts + item-diff.spec.ts         # MỚI: so sánh hàng (hàm thuần)
│   ├── order-writer.ts                          # SỬA: chụp standard_items khi tạo
│   └── orders.service.ts                        # SỬA: chụp lại khi đổi gói; trả itemDiff
├── src/courier-orders/courier-orders.service.ts # SỬA: trả itemDiff
├── src/announcements/                           # MỚI
│   ├── announcements.controller.ts              # /announcements (ADMIN)
│   ├── courier-announcements.controller.ts      # /me/announcements (COURIER)
│   ├── announcements.service.ts
│   ├── dto/announcement.dto.ts
│   └── announcements.module.ts
├── src/notifications/messages.ts                # SỬA: tin ANNOUNCEMENT
├── src/settings/…                               # SỬA: phone
├── src/seed/…                                   # SỬA: hàng chuẩn giả cho gói, số điện thoại giả
└── test/
    ├── catalog.e2e-spec.ts                      # SỬA: hàng chuẩn, steps, ITEMS_MOVED
    ├── template-photos.e2e-spec.ts              # MỚI
    ├── order-standard-items.e2e-spec.ts         # MỚI: chụp, đổi gói, itemDiff (quản lý và nhân viên)
    ├── announcements.e2e-spec.ts                # MỚI
    ├── courier-catalog.e2e-spec.ts              # MỚI
    ├── settings… (e2e hiện có)                  # SỬA: phone
    └── permission-matrix.e2e-spec.ts            # SỬA

packages/core/lib/src/
├── network/api_client.dart                      # SỬA: HttpApiClient.upload(path, bytes, contentType)
└── text/fold_vietnamese.dart (+ test)           # MỚI: bỏ dấu để tìm

apps/admin/lib/
├── app/admin_shell.dart                         # SỬA: mục Thông báo
├── features/catalog/
│   ├── data/catalog_repository.dart             # SỬA: items của gói, steps, ảnh (upload/delete/order)
│   └── presentation/widgets/
│       ├── package_dialog.dart                  # SỬA: bảng hàng chuẩn
│       ├── template_dialog.dart                 # SỬA: bỏ hàng, thêm cách bày
│       └── template_photos_panel.dart           # MỚI
├── features/orders/
│   ├── data/order_input.dart, order_models.dart # SỬA: hàng từ gói; đọc itemDiff
│   └── presentation/screens/order_form_page.dart # SỬA: chọn gói điền hàng, nhãn so sánh
├── features/announcements/                      # MỚI: data/announcements_repository.dart, presentation/screens/announcements_page.dart
└── features/settings/…                          # SỬA: ô số điện thoại

apps/mobile/lib/
├── main.dart                                    # SỬA: mở box catalog_cache, announcements_cache; nối controller; đăng xuất xóa cả hai
├── app/home_shell.dart                          # SỬA: số chưa đọc trên tab Khác, mở announcement/<id>
├── features/push/push_service.dart              # SỬA: nhận route announcement/<id>
├── features/assigned_orders/
│   ├── data/courier_order.dart                  # SỬA: change/from*, itemDiff
│   └── presentation/screens/assigned_order_detail_screen.dart # SỬA: lối vào gói, mẫu; nhãn so sánh
├── features/catalog/                            # MỚI
│   ├── data/catalog_models.dart, catalog_repository.dart, catalog_cache.dart
│   └── presentation/
│       ├── controllers/catalog_controller.dart
│       └── screens/catalog_screen.dart, package_screen.dart, template_screen.dart, company_screen.dart
├── features/announcements/                      # MỚI
│   ├── data/announcement_models.dart, announcements_repository.dart, announcements_cache.dart
│   └── presentation/controllers/announcements_controller.dart, screens/announcements_screen.dart, announcement_screen.dart
└── features/more/presentation/screens/more_page.dart  # SỬA: ba mục mới

apps/*/test/…                                    # phản chiếu lib/, gồm test fromJson trên JSON của contracts/api.md
```

**Structure Decision**:
- Theo `docs/structure-standard.md`: backend thêm module `announcements`; tra cứu nằm trong module `catalog` có sẵn; so sánh hàng thuộc `orders`.
- App nhân viên thêm hai tính năng `catalog` và `announcements`, mỗi tính năng một box Hive riêng, không import phần bên trong của nhau.
- Hàm bỏ dấu đặt ở `packages/core` để hai app cùng dùng.
- Không có thư mục cấp gốc mới.

## Complexity Tracking

Không có.
