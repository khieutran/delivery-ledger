# Chuẩn cấu trúc dự án

Phiên bản 1.0 | 07/11/2026

Mọi code mới phải theo chuẩn này. Bộ quy chuẩn `.specify/memory/constitution.md` (nguyên tắc IX) bắt buộc bước `plan` của mỗi phase kiểm tra tài liệu này.

Chuẩn được rút ra từ hai bài viết về [NestJS](https://encore.dev/articles/nestjs-project-structure-best-practices) và [Flutter](https://www.pravux.com/best-practices-for-folder-structure-in-large-flutter-projects-2025-guide/), rồi điều chỉnh theo dự án. Khi hai bài viết khác tài liệu này, theo tài liệu này.

## 1. Nguyên tắc

1. **Chia theo tính năng, không chia theo tầng.** Xóa một tính năng thì chủ yếu xóa một thư mục.
2. **Mỗi thứ có đúng một chỗ.** Không biết đặt ở đâu thì sửa chuẩn này trước, không đặt tạm.
3. **Chưa cần thì chưa tạo.** Không tạo thư mục rỗng hay tầng trừu tượng cho tương lai.
4. **Không để code thừa.** Không có `_v2`, `_new`, `_old`. Thay xong thì xóa bản cũ cùng commit.

## 2. Cấu trúc repo

```text
apps/
├── mobile/             # App nhân viên (Android, iOS)
└── admin/              # Trang quản lý (Flutter Web)
packages/
└── core/               # Code dùng chung cho hai ứng dụng
backend/                # NestJS, Prisma, Docker Compose
docs/                   # Tài liệu toàn dự án
specs/NNN-ten-phase/    # Spec Kit, mỗi phase một thư mục
scripts/                # Script kiểm thử và vận hành
.specify/               # Quy chuẩn và mẫu Spec Kit
.github/workflows/      # CI
Makefile                # Lệnh chung: up, down, seed, check
```

Không thêm thư mục cấp gốc mới nếu chưa sửa chuẩn này.

## 3. Backend

```text
backend/src/
├── main.ts
├── app.module.ts
├── <tinh-nang>/                  # auth, users, orders...
│   ├── dto/
│   │   └── create-order.dto.ts   # Dữ liệu vào và ra của API
│   ├── <tinh-nang>.module.ts
│   ├── <tinh-nang>.controller.ts
│   ├── <tinh-nang>.service.ts
│   └── <tinh-nang>.service.spec.ts
├── common/                       # Thứ dùng toàn backend: filter, lỗi
├── config/                       # Đọc và kiểm tra biến môi trường
├── prisma/                       # Kết nối cơ sở dữ liệu
├── seed/                         # Dữ liệu giả
└── cli/                          # Lệnh chạy tay
backend/prisma/                   # schema.prisma, migrations
backend/test/                     # Test e2e và tích hợp, support/
```

**Quy tắc:**

- Mỗi tính năng là một module. Dịch vụ nào cũng thuộc module của chính nó, không khai báo nhờ ở module khác.
- Chỉ `exports` những gì module khác cần. `@Global()` chỉ dùng cho config và Prisma.
- Controller chỉ xử lý HTTP. Nghiệp vụ nằm trong service. Kiểm tra dữ liệu đầu vào nằm trong `dto/`.
- Mỗi handler phải khai báo quyền. Không trả thẳng model Prisma ra API, phải qua hàm chuyển đổi trong `dto/`.
- Thứ chỉ một tính năng dùng thì ở trong tính năng đó, kể cả guard và decorator. `common/` chỉ cho thứ dùng ở nhiều tính năng.
- Không phụ thuộc vòng giữa các module, không dùng `forwardRef()`.
- Mọi thay đổi cơ sở dữ liệu qua migration. Tiền luôn tính ở backend.
- Không dùng `console.log` trong code chạy trong server.

## 4. Ứng dụng Flutter

```text
apps/<app>/lib/
├── main.dart                     # Giữ ở đây, theo mặc định của Flutter
├── app/                          # App, theme, điều hướng
├── features/
│   └── <tinh_nang>/
│       ├── data/                 # Gọi API, model, repository
│       └── presentation/
│           ├── screens/
│           ├── widgets/
│           └── controllers/      # Trạng thái của màn hình
└── shared/                       # Widget dùng ở nhiều tính năng của app này
apps/<app>/test/                  # Phản chiếu cấu trúc lib/
```

**Quy tắc:**

- Không tạo `domain/` hay `use_cases/` theo mặc định. Logic nghiệp vụ nằm ở backend. Chỉ thêm khi một tính năng có logic thật trên máy và ghi lý do trong `plan.md`.
- Một tính năng không import phần bên trong của tính năng khác. Cần dùng chung thì chuyển vào `shared/` hoặc `packages/core`.
- Màn hình không gọi API trực tiếp, phải qua `data/` hoặc controller.
- Chữ hiển thị là tiếng Việt, theo bộ quy chuẩn.

## 5. packages/core

```text
packages/core/lib/
├── so_giao_hang_core.dart        # Nơi xuất duy nhất
└── src/
    ├── network/                  # ApiClient, ApiConfig
    ├── auth/                     # Phiên, đăng nhập, đổi mật khẩu, hồ sơ
    └── health/                   # Kiểm tra kết nối
packages/core/test/               # Phản chiếu src/
```

- Chỉ đưa vào đây thứ mà **cả hai ứng dụng** dùng. Mới một ứng dụng dùng thì để trong ứng dụng đó.
- Ứng dụng chỉ import `package:so_giao_hang_core/so_giao_hang_core.dart`, không import vào `src/`.
- Không chứa logic riêng của app nhân viên hay trang quản lý.

## 6. Đặt tên

| Loại | Quy tắc | Ví dụ |
|---|---|---|
| Thư mục tính năng backend | Chữ thường, gạch nối | `security-log/` |
| File backend | `<ten>.<loai>.ts` | `orders.service.ts` |
| Test đơn vị backend | Cạnh file gốc, `.spec.ts` | `orders.service.spec.ts` |
| Test e2e backend | `backend/test/`, `.e2e-spec.ts` | `orders.e2e-spec.ts` |
| Thư mục và file Dart | `snake_case` | `staff_page.dart` |
| Màn hình Flutter | `_screen.dart`, trang web `_page.dart` | `login_screen.dart` |
| Test Dart | Trùng tên file, thêm `_test.dart` | `login_screen_test.dart` |
| Tên trong code và tên file | Tiếng Anh | `SessionController` |
| Chữ hiển thị, tài liệu | Tiếng Việt | |

## 7. Kích thước file

Nên dưới 300 dòng. Quá 500 dòng thì phải tách, không tính file sinh tự động. Ngoại lệ phải ghi lý do trong `plan.md`.

## 8. Thêm một tính năng

1. Xác định thuộc tính năng nào. Tính năng mới thì tạo đúng cây ở mục 3 hoặc 4.
2. Backend: tạo module, service, controller, `dto/`, và khai báo quyền.
3. Cập nhật bảng quyền trong `backend/test/permission-matrix.e2e-spec.ts` nếu thêm route.
4. Flutter: đặt trong `features/<tinh_nang>/`, test ở đường dẫn tương ứng.
5. Dùng chung cho hai ứng dụng thì chuyển vào `packages/core`.
6. Chạy `make check`.

## 9. Code cũ

`apps/mobile/lib/core/`, `data/` và `presentation/` là code trước Phase 1, chia theo tầng. Đây là phần **đóng băng**:

- Không thêm file mới vào đó.
- Chỉ sửa lỗi hoặc thay đổi nhỏ cần thiết.
- Không viết lại riêng để hợp chuẩn. Phần nào được phase sau thay thì xóa lúc đó.

## 10. Chênh lệch hiện tại

Những điểm chưa theo chuẩn, xử lý trong đợt chỉnh cấu trúc:

| Vị trí | Chênh lệch | Hướng xử lý |
|---|---|---|
| `backend/src/security-log/` | Chưa có module riêng | Thêm `security-log.module.ts` |
| `backend/src/auth/auth.controller.ts` | Kiểm tra dữ liệu nằm trong controller | Chuyển vào `auth/dto/` |
| `backend/src/me/`, `backend/src/auth/user-response.ts` | Tách rời khỏi tính năng người dùng | Gom vào `backend/src/users/` |
| `apps/mobile/lib/presentation/screens/auth/`, `connection/` | Code mới nằm trong phần đóng băng | Chuyển sang `features/` |
| `apps/mobile/lib/presentation/` | Code thừa: `delivery_screen.dart`, `screens/delivery/widgets/order_card.dart`, `widgets/order_card_v2.dart`, `section_card.dart`, `status_badge.dart`, `widgets.dart` | Xóa |
| `apps/mobile/lib/presentation/screens/delivery/delivery_screen_v2.dart` | Tên có `_v2`, quá 500 dòng | Đổi tên khi phase sau thay, theo mục 9 |
| `apps/admin/lib/` | Phẳng | Chia `app/`, `features/` |
| `packages/core/lib/src/` | Phẳng | Chia `network/`, `auth/`, `health/` |

## 11. Sửa chuẩn này

Sửa trong cùng nhánh với thay đổi cần đến nó, tăng phiên bản ở đầu file và được chủ dự án đồng ý.
