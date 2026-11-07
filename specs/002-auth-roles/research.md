# Research: Phase 1

Kiểm tra ngày 07/11/2026.

## Băm mật khẩu
- **Decision**: `scrypt` có sẵn trong `node:crypto`, N=32768, r=8, p=1, muối ngẫu nhiên 16 byte, lưu dạng `scrypt$N$r$p$salt$hash`, so sánh bằng `timingSafeEqual`.
- **Rationale**: Không thêm phụ thuộc. Đo trên máy này khoảng 94 ms mỗi lần. Lưu tham số trong chuỗi để tăng độ khó về sau.
- **Alternatives**: `argon2` và `bcrypt` cần biên dịch hoặc script cài đặt, không hợp với `npm ci --ignore-scripts`.

## Phiên đăng nhập
- **Decision**: Mã phiên ngẫu nhiên 32 byte, gửi qua `Authorization: Bearer`, backend chỉ lưu SHA-256 của mã.
- **Rationale**: FR-006 và FR-007 cần thu hồi ngay, FR-005 cần tính theo lần hoạt động cuối. Lưu ở máy chủ đáp ứng trực tiếp. Lộ cơ sở dữ liệu cũng không lộ mã dùng được.
- **Alternatives**: JWT phải thêm danh sách thu hồi, mất ưu điểm chính và phức tạp hơn với quy mô này.

## Mặc định từ chối
- **Decision**: Một `AuthGuard` đăng ký toàn cục qua `APP_GUARD`. Mỗi handler phải khai báo `@Public()`, `@Authenticated()` hoặc `@Roles(...)`. Không khai báo thì trả 403.
- **Rationale**: Đáp ứng FR-009 và SC-003: quên khai báo là bị chặn, không phải bị hở.
- **Alternatives**: Gắn guard từng controller thì quên một chỗ là hở.

## Mật khẩu tạm
- **Decision**: Guard chặn mọi chức năng khi `mustChangePassword` đúng, trừ handler có `@AllowTemporaryPassword()`.
- **Rationale**: Ép ở backend theo FR-011, không dựa vào giao diện.

## Chống dò tài khoản
- **Decision**: Sai số điện thoại, sai mật khẩu, tài khoản khóa và đang tạm khóa đều trả cùng `INVALID_CREDENTIALS`. Số không tồn tại vẫn chạy băm giả để thời gian tương đương.
- **Rationale**: FR-003 và edge case tạm khóa. Lỗi `WRONG_APP` chỉ trả sau khi mật khẩu đúng nên không lộ gì cho người lạ.
- **Alternatives**: Giới hạn theo IP để sang Phase 10 cùng HTTPS, vì chưa mở ra Internet.

## Kiểm tra dữ liệu đầu vào
- **Decision**: Hàm kiểm tra tự viết cho 5 loại yêu cầu.
- **Rationale**: Ít loại yêu cầu, tránh thêm `class-validator`. Xem lại khi Phase 2 có nhiều biểu mẫu hơn.

## Lưu phiên trên máy
- **Decision**: `flutter_secure_storage` 11.2.0 sau giao diện `SessionStore`.
- **Rationale**: Dùng Keystore trên Android (FR-008). Trên web dữ liệu nằm trong bộ nhớ trình duyệt, không an toàn bằng cookie `HttpOnly`.
- **Alternatives**: Cookie `HttpOnly` cho web an toàn hơn trước XSS nhưng phải thêm CORS có credentials và chống CSRF. Chấp nhận rủi ro khi còn chạy nội bộ; xem lại ở Phase 10. Mã hóa trên web có thể chỉ hoạt động trong ngữ cảnh an toàn: `localhost` được, còn VM dùng HTTP thường có thể hỏng. HTTPS ở Phase 10 là bắt buộc, phải kiểm chứng lại lúc đó.

## Phát hiện tài khoản bị khóa trên app
- **Decision**: `SessionController` gọi `GET /me` khi mở app, khi quay lại app và mỗi 60 giây khi app đang mở. Trả 401 thì về màn hình đăng nhập. Lỗi mạng thì giữ nguyên phiên.
- **Rationale**: Màn hình hiện có không gọi backend, nên nếu không kiểm tra thì nhân viên bị khóa vẫn ở trong app. Đáp ứng SC-004 và edge case mất mạng.

## Lệnh đặt lại mật khẩu quản lý
- **Decision**: Lệnh `make reset-admin-password PHONE=...` chạy `dist/cli/reset-admin-password.js` trong container, in mật khẩu tạm và thu hồi các phiên.
- **Rationale**: Không có ai cấp cao hơn quản lý. Lệnh này chạy được ở production vì cần cho vận hành thật.

## Mật khẩu mẫu
- **Decision**: Seed đặt mật khẩu mẫu `SoGiaoHang@2026` cho 2 tài khoản giả, `mustChangePassword = false`, chỉ đặt khi tài khoản chưa có mật khẩu.
- **Rationale**: FR-022. Chạy lại seed không ghi đè mật khẩu đã đổi. Seed vẫn bị chặn ở production.
