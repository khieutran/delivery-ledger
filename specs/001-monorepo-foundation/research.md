# Research: Phase 0

Các phiên bản được kiểm tra ngày 06/11/2026 trên npm, Docker Hub và kênh phát hành Flutter.

## Backend
- **Decision**: NestJS 12 trên Node 24 LTS.
- **Rationale**: Chủ dự án chốt. Có sẵn cấu trúc module, guard cho phân quyền ở Phase 1. Node 24 đáp ứng yêu cầu của Prisma.
- **Alternatives**: Express thuần (phải tự dựng cấu trúc), Dart Frog (ít tài liệu hơn cho nghiệp vụ tài chính).

## Truy cập dữ liệu và migration
- **Decision**: Prisma 7.10.1, ghim phiên bản.
- **Rationale**: Migration lưu dạng SQL trong git, kiểu dữ liệu chặt. Nhãn `latest` trên npm đang trỏ vào `8.0.0-rc.30`, nên không được cài không ghim.
- **Alternatives**: TypeORM 1.1 (migration kém chặt hơn), SQL thuần (tốn công cho các phase sau).

## Cơ sở dữ liệu
- **Decision**: PostgreSQL 18 Alpine, dữ liệu trong named volume.
- **Rationale**: Bản lớn mới nhất có trên Docker Hub; số liệu tài chính cần truy vấn quan hệ.

## Khởi động và migration tự động
- **Decision**: Container backend chạy `prisma migrate deploy` trước khi chạy server, Compose dùng healthcheck và `up --wait`.
- **Rationale**: Migration lỗi thì container dừng, backend không chạy với cấu trúc dở dang, đúng edge case trong spec.
- **Alternatives**: Service migrate riêng (thêm phần phải quản lý, chưa cần với một instance).

## Kiểm tra cấu hình môi trường
- **Decision**: Hàm kiểm tra chạy lúc khởi động, thiếu mục nào thì dừng và nêu tên mục đó.
- **Rationale**: Đáp ứng edge case thiếu cấu hình mà không cần thêm thư viện.

## Chặn nạp dữ liệu giả trên production
- **Decision**: Lệnh seed thoát với lỗi khi `APP_ENV=production`. Seed dùng `upsert` theo số điện thoại.
- **Rationale**: Đáp ứng FR-007 và FR-008.

## Quản lý monorepo Dart
- **Decision**: Pub workspace có sẵn của Dart.
- **Alternatives**: Melos (công cụ thêm, chưa cần với 3 gói).

## Nâng Flutter
- **Decision**: Chốt Flutter 3.38.10, cài ở `~/flutter-3.38.10`; giữ nguyên `~/flutter`.
- **Rationale**: Flutter 3.41.9, 3.44.0, 3.44.9 và 3.47.9 không khởi tạo được trên máy macOS 13 Intel vì Dart VM yêu cầu macOS 14; Flutter 3.38.10 chạy được và đã build APK Android mẫu thành công.

## Cấu hình địa chỉ backend
- **Decision**: `--dart-define=API_BASE_URL=...`. Mặc định `http://localhost:3000`; máy ảo Android dùng `http://10.0.2.2:3000`.
- **Rationale**: Đáp ứng FR-010, không cần file cấu hình đi kèm app.

## Truy cập từ trình duyệt
- **Decision**: Backend chỉ cho phép origin liệt kê trong `CORS_ORIGINS`.
- **Rationale**: Flutter Web chạy khác cổng nên cần CORS, nhưng không mở cho mọi nguồn. Khi phát triển, cố định `--web-port=8080` vì cổng mặc định của Flutter Web là ngẫu nhiên.

## Kiểm tra tự động
- **Decision**: `make check` chạy `gitleaks`, analyze và test của mọi phần. GitHub Actions gọi cùng các bước đó.
- **Rationale**: Repo sắp có kho `delivery-ledger` trên GitHub, nhưng lệnh trên máy vẫn dùng được khi chưa đẩy code.

## Hoãn iOS
- **Decision**: Phase 0 chỉ kiểm chứng Android và web.
- **Rationale**: Máy chưa có Xcode, và macOS 13 có thể không chạy được Xcode mới. Quyết định lại trước Phase 5.
