# Quickstart: kiểm chứng Phase 0

**Chuẩn bị**: Docker, Node 24, Flutter theo phiên bản đã chốt, Android SDK và Chrome. Sao chép `backend/.env.example` thành `backend/.env`.

| # | Kịch bản | Thao tác | Kết quả mong đợi | Liên quan |
|---|---|---|---|---|
| 1 | Khởi động | `make up` trên máy chưa có dữ liệu, rồi `curl -i localhost:3000/health` | HTTP 200, `status: ok`, `database: up` | US1, SC-001 |
| 2 | Mất cơ sở dữ liệu | Tắt riêng container PostgreSQL, gọi lại `/health` | HTTP 503, `database: down` | US1 |
| 3 | Thiếu cấu hình | Bỏ một mục trong `.env`, chạy `make up` | Backend dừng và nêu tên mục thiếu | Edge case |
| 4 | Dữ liệu giả | Chạy `make seed` 3 lần, đếm bảng `users` | Đúng 2 người dùng | US2, SC-005 |
| 5 | Chặn production | Chạy seed với `APP_ENV=production` | Lệnh thất bại, dữ liệu không đổi | FR-008 |
| 6 | Giữ dữ liệu | `make down`, rồi `make up` | Dữ liệu còn nguyên | FR-005 |
| 7 | Trang quản lý | Chạy `apps/admin` trên Chrome với `--web-port=8090` | Hiện đã kết nối cùng phiên bản trong 3 giây | US3, SC-002 |
| 8 | App nhân viên | Chạy `apps/mobile` trên máy ảo với `API_BASE_URL=http://10.0.2.2:3000`, mở màn hình kết nối | Hiện đã kết nối cùng phiên bản | US3, SC-002 |
| 9 | Mất kết nối | `make down`, xem hai ứng dụng, bấm thử lại | Thông báo tiếng Việt trong 10 giây, không treo | US3, SC-003 |
| 10 | App cũ không hỏng | Test và build APK của `apps/mobile` | Test cũ pass, build thành công, app mở được | US4, SC-004 |
| 11 | Kiểm tra toàn repo | `make check`, sau đó làm hỏng một test rồi chạy lại | Lần đầu pass; lần sau fail và chỉ ra phần lỗi | US5, SC-006 |
| 12 | Quét bí mật | `gitleaks` trong `make check`, quét cả lịch sử git | Không phát hiện bí mật | SC-007 |
| 13 | Cổng bị chiếm | Chiếm cổng 3000 rồi `make up` | Báo lỗi rõ, không treo | Edge case |
| 14 | Migration lỗi | Dùng migration hỏng rồi `make up` | Container backend dừng, server không chạy | Edge case |
