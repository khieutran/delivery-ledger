# Ghi nhớ dự án — Phase 0

## Cấu trúc hiện tại

| Đường dẫn | Vai trò |
|---|---|
| `apps/mobile/` | App nhân viên Flutter, Android và mã iOS cũ; applicationId `com.tvkhieu98.sogiaohang`, tên hiển thị Sổ Giao Hàng |
| `apps/admin/` | Trang quản lý Flutter Web hiện chỉ hiển thị trạng thái kết nối |
| `packages/core/` | `ApiConfig`, `HealthClient` và `ConnectionStatusView` dùng chung |
| `backend/` | NestJS 12, Prisma 7.10.1, PostgreSQL 18 qua Docker Compose |
| `specs/001-monorepo-foundation/` | Spec Kit, quickstart và kết quả kiểm chứng Phase 0 |

Ba gói Dart dùng pub workspace ở `pubspec.yaml` gốc và cùng `pubspec.lock`. Công cụ được chốt trong `.tool-versions`: Node 24.18.0 và Flutter 3.38.10 tại `$HOME/flutter-3.38.10`.

## Luồng hiện có

Backend có `GET /health` trả trạng thái, phiên bản và tình trạng cơ sở dữ liệu. Seed trong `backend/src/seed/seed.ts` tạo hai người dùng giả qua `make seed`, chạy lặp không tạo trùng và chặn `APP_ENV=production`. Chưa có đăng nhập hoặc API nghiệp vụ.

Admin và màn hình kiểm tra kết nối của mobile gọi `/health` qua package core. Địa chỉ API lấy từ `--dart-define=API_BASE_URL=...`; admin dùng cổng web 8090 trong hướng dẫn, mobile trên Android Emulator dùng địa chỉ host `10.0.2.2:3000`.

App nhân viên vẫn giữ các màn hình giao hàng, thu nhập và thêm đơn từ trước Phase 0. Dữ liệu của các màn hình đó nằm cục bộ trong Hive qua `apps/mobile/lib/data/local/database_service.dart`; backend Phase 0 chưa nhận hoặc đồng bộ dữ liệu nghiệp vụ. Các lớp hiện hữu gồm model và repository ở `apps/mobile/lib/data/`, màn hình và viewmodel ở `apps/mobile/lib/presentation/`, cùng tiện ích và theme ở `apps/mobile/lib/core/`. Các adapter `*.g.dart` vẫn được theo dõi trong git.

## Chuẩn cấu trúc

Code mới theo [docs/structure-standard.md](docs/structure-standard.md). Thư mục cũ trong `apps/mobile/lib` là phần đóng băng.

## Chạy và kiểm chứng

- `make up`, `make down`, `make seed`: chạy backend và dữ liệu mẫu; cấu hình cục bộ trong `backend/.env`, sao chép từ `.env.example`.
- `make test-backend`: tạo PostgreSQL test, áp migration, chạy Jest, rồi dừng container test.
- `make check`: Gitleaks quét lịch sử git; Flutter analyze và test cho mobile, admin, core; lint, build và test backend. Warning của analyzer làm check fail, info được bỏ qua.
- `scripts/test-startup.sh`: kiểm tra khởi động và lỗi cấu hình/migration/cổng.
- `scripts/test-check.sh`: cố ý làm fail test ở từng phần rồi xóa probe.

Lệnh chi tiết để bắt đầu từ một bản clone nằm trong [README.md](README.md). Kết quả và giới hạn kiểm chứng nằm trong [verification.md](specs/001-monorepo-foundation/verification.md).

## Chưa có trong Phase 0

Đăng nhập, phân quyền cho API nghiệp vụ, đồng bộ dữ liệu Hive với backend, và triển khai lên VM chưa được làm. iOS chưa được build lại trên máy phát triển này vì thiếu Xcode.
