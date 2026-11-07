# Quickstart: kiểm chứng Phase 1

**Chuẩn bị**: như Phase 0. Chạy `make up`, `make seed`. Tài khoản mẫu: `0900000001` (quản lý), `0900000002` (nhân viên), mật khẩu `SoGiaoHang@2026`. Chạy máy ảo theo đúng quy trình trong README.

| # | Kịch bản | Thao tác | Kết quả mong đợi | Liên quan |
|---|---|---|---|---|
| 1 | Chưa đăng nhập | Mở trang quản lý và app | Chỉ thấy màn hình đăng nhập | US1 |
| 2 | Đăng nhập đúng | Đăng nhập trên từng ứng dụng | Vào được, trong dưới 30 giây | US1, SC-001 |
| 3 | Sai ứng dụng | Tài khoản nhân viên vào web, quản lý vào app | Bị từ chối, nêu rõ không dùng được ở ứng dụng này | US1 |
| 4 | Sai mật khẩu | Nhập sai, rồi nhập số không tồn tại | Hai thông báo giống hệt nhau | FR-003 |
| 5 | Tạm khóa | Sai 5 lần rồi nhập đúng | Vẫn bị từ chối | FR-004 |
| 6 | Giữ phiên | Đóng mở lại ứng dụng | Không phải đăng nhập lại | US1 |
| 7 | Đăng xuất | Lưu mã phiên, đăng xuất, dùng lại mã cũ gọi `/me` | HTTP 401 | FR-006 |
| 8 | Bảng quyền | Gọi mọi chức năng bằng `curl` với 3 trường hợp | Đúng bảng ở FR-010 | US2, SC-002 |
| 9 | Tạo nhân viên | Quản lý tạo, nhân viên đăng nhập bằng mật khẩu tạm | Bị buộc đổi mật khẩu; đổi xong vào được; dưới 3 phút | US3, US4, SC-006 |
| 10 | Khóa khi đang dùng | Nhân viên trong app, quản lý khóa | Trong tối đa 60 giây app kiểm tra lại và về màn hình đăng nhập, không đăng nhập lại được. Quay lại app thì kiểm tra ngay | US3, SC-004 |
| 11 | Mở khóa | Quản lý mở khóa | Nhân viên đăng nhập lại được | US3 |
| 12 | Đặt lại mật khẩu | Quản lý đặt lại | Phiên cũ hết hiệu lực, mật khẩu tạm dùng được | US3 |
| 13 | Mất mạng trên app | Tắt backend khi đang đăng nhập | Không bị đăng xuất, màn hình cục bộ vẫn dùng được | Edge case |
| 14 | Quản lý quên mật khẩu | `make reset-admin-password PHONE=0900000001` | In mật khẩu tạm, phiên cũ hết hiệu lực | Assumptions |
| 15 | Không lộ mật khẩu | Quét cơ sở dữ liệu và log sau các kịch bản trên | Không có mật khẩu đọc được | SC-005 |
| 16 | Không hồi quy | `make check`, `bash scripts/test-startup.sh`, quickstart Phase 0 | Vẫn đạt | SC-007 |
