# Ghi nhớ dự án

## Cấu trúc hiện tại

| Đường dẫn | Vai trò |
|---|---|
| `apps/mobile/` | App nhân viên Flutter, Android và mã iOS cũ; applicationId `com.tvkhieu98.sogiaohang`, tên hiển thị Sổ Giao Hàng |
| `apps/admin/` | Trang quản lý Flutter Web: đơn hàng (lọc quận, nhập Excel, tạo/sửa/hủy), bảng giá và mẫu, nhân viên |
| `packages/core/` | Dùng chung: gọi API, phiên đăng nhập, form đăng nhập, màn mở đầu, màu và font thương hiệu |
| `backend/` | NestJS 12, Prisma 7.10.1, PostgreSQL 18 qua Docker Compose |
| `specs/` | Spec Kit của từng phase: 001 nền tảng, 002 đăng nhập, 003 màn mở đầu, 004 các màn app nhân viên |

Ba gói Dart dùng pub workspace ở `pubspec.yaml` gốc và cùng `pubspec.lock`. Công cụ được chốt trong `.tool-versions`: Node 24.18.0 và Flutter 3.38.10 tại `$HOME/flutter-3.38.10`.

## Luồng hiện có

Backend có `GET /health` trả trạng thái, phiên bản và tình trạng cơ sở dữ liệu. Seed trong `backend/src/seed/seed.ts` tạo hai người dùng giả qua `make seed` với mật khẩu `123456`, chạy lặp không tạo trùng và chặn `APP_ENV=production`. Có API gói, mẫu, đơn và nhập Excel cho quản lý (`backend/src/catalog`, `backend/src/orders`).

Admin và màn hình kiểm tra kết nối của mobile gọi `/health` qua package core. Địa chỉ API lấy từ `--dart-define=API_BASE_URL=...`; admin dùng cổng web 8090 trong hướng dẫn, mobile trên Android Emulator dùng địa chỉ host `10.0.2.2:3000`.

App nhân viên có màn mở đầu có hoạt ảnh, ba tab Giao Hàng, Thu Nhập, Khác, cùng màn chi tiết, thêm và sửa đơn trong `apps/mobile/lib/features/`. Đơn hàng vẫn lưu cục bộ trong Hive qua `apps/mobile/lib/data/local/database_service.dart`, tiền tính bằng `apps/mobile/lib/core/utils/fee_calculator.dart`; backend chưa nhận đơn. Các adapter `*.g.dart` vẫn được theo dõi trong git. Trang quản lý không có hoạt ảnh, dùng màn đăng nhập hai cột.

## Chuẩn cấu trúc

Code mới theo [docs/structure-standard.md](docs/structure-standard.md). `apps/mobile/lib/data/` và `apps/mobile/lib/core/utils/` là phần đóng băng, Phase 2 thay.

## Chạy và kiểm chứng

- `make up`, `make down`, `make seed`: chạy backend và dữ liệu mẫu; cấu hình cục bộ trong `backend/.env`, sao chép từ `.env.example`.
- `make test-backend`: tạo PostgreSQL test, áp migration, chạy Jest, rồi dừng container test.
- `make check`: Gitleaks quét lịch sử git; Flutter analyze và test cho mobile, admin, core; lint, build và test backend. Warning của analyzer làm check fail, info được bỏ qua.
- `scripts/test-startup.sh`: kiểm tra khởi động và lỗi cấu hình/migration/cổng.
- `scripts/test-check.sh`: cố ý làm fail test ở từng phần rồi xóa probe.

Lệnh chi tiết để bắt đầu từ một bản clone nằm trong [README.md](README.md). Kết quả và giới hạn kiểm chứng nằm trong [verification.md](specs/001-monorepo-foundation/verification.md).

## Đăng nhập và phân quyền

Đăng nhập bằng số điện thoại và mật khẩu. Phiên lưu ở backend, chỉ giữ SHA-256 của mã phiên, nên thu hồi được ngay. `AuthGuard` mặc định từ chối: mỗi handler phải khai báo `@Public`, `@Authenticated` hoặc `@Roles`. Quản lý chỉ dùng trang web, nhân viên chỉ dùng app. Mật khẩu tạm bị chặn mọi chức năng trừ `/me`, `/me/password`, `/auth/logout`.

App kiểm tra phiên khi mở, khi quay lại app và mỗi 60 giây, mất mạng thì giữ phiên.

## Chưa có

Chia đơn cho nhân viên (Phase 3), app nhân viên nhận đơn từ máy chủ, đồng bộ dữ liệu Hive, triển khai lên VM, HTTPS. iOS chưa được kiểm chứng vì chưa có Xcode. Chụp ảnh đơn thật chưa có, ba ô ảnh hiện chỉ đánh dấu.
