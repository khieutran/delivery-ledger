# Research: Phase 3 chia đơn và nhân viên nhận đơn

## R1. Gửi thông báo đẩy từ backend

- **Decision**: Gọi thẳng FCM HTTP v1 (`POST https://fcm.googleapis.com/v1/projects/{project}/messages:send`) bằng `fetch` của Node 24. Lấy access token từ file service account bằng `google-auth-library` 11.3.3. Không dùng `firebase-admin`.
- **Rationale**: Phase này chỉ cần gửi tin tới một token. `google-auth-library` chỉ lo ký JWT và đổi token, nhỏ hơn nhiều so với `firebase-admin` (kéo theo Firestore, Storage...). Lỗi `UNREGISTERED` hoặc `INVALID_ARGUMENT` của FCM được dùng để xóa token chết.
- **Alternatives**: `firebase-admin` 14.5.0, đầy đủ nhưng nặng, phần lớn không dùng. Tự ký JWT bằng `crypto`, ít phụ thuộc nhất nhưng tự viết phần bảo mật là rủi ro không đáng.

## R2. Bộ gửi giả khi chưa có cấu hình

- **Decision**: Biến môi trường `PUSH_DRIVER` nhận `fcm` hoặc `fake`. Mặc định `fcm` nếu có file `FIREBASE_CREDENTIALS_FILE`, ngược lại `fake`. Cả hai bộ gửi đều ghi mỗi thông báo vào bảng `notifications` với kết quả `SENT`, `FAILED` hoặc `FAKE`.
- **Rationale**: Test e2e chạy máy chủ ở tiến trình riêng nên không đọc được bộ nhớ; đọc bảng `notifications` là cách kiểm tra ai nhận gì. CI và máy không có khóa vẫn chạy đủ logic. Bảng này cũng giúp quản lý tra lại khi nhân viên nói không nhận được.
- **Alternatives**: Bộ gửi giả lưu trong bộ nhớ, không test được qua e2e. Hàng đợi riêng (outbox, worker), quá mức cho vài chục thông báo mỗi ngày.

## R3. Gửi thông báo không làm chậm hoặc làm hỏng việc chia

- **Decision**: Thao tác chia ghi đơn, lịch sử và các dòng `notifications` trạng thái `PENDING` trong cùng transaction. Sau khi commit, dịch vụ gửi chạy nền trong tiến trình, cập nhật từng dòng sang `SENT`, `FAILED` hoặc `FAKE`. Khi máy chủ khởi động lại, các dòng `PENDING` quá 1 phút được gửi lại một lần.
- **Rationale**: Chia luôn thành công kể cả khi Google lỗi (spec Edge Cases). Không mất thông báo khi máy chủ tắt giữa chừng. Đủ đơn giản cho quy mô hiện tại.
- **Alternatives**: Gửi đồng bộ trong request, quản lý phải chờ Google. Gửi rồi mới ghi, mất dấu khi lỗi.

## R4. Gắn token thông báo với phiên đăng nhập

- **Decision**: Bảng `devices` gồm `token` (duy nhất), `userId`, `sessionId`, `platform`. App gửi token sau khi đăng nhập và khi FCM cấp token mới. Thu hồi phiên (đăng xuất, khóa tài khoản, đặt lại mật khẩu) xóa thiết bị của phiên đó. Một token đăng ký lại bởi người khác thì chuyển chủ.
- **Rationale**: Đáp ứng FR-011 và Edge Case "máy cũ đã đăng xuất không nhận nữa" mà không cần thêm luồng riêng; mọi đường thu hồi phiên đã có sẵn ở Phase 1.
- **Alternatives**: Gắn token theo người dùng, máy đã đăng xuất vẫn nhận thông báo.

## R5. Trạng thái đơn

- **Decision**: Thêm `ASSIGNED` và `CONTACTED` vào `order_status`. Chuyển trạng thái: `NEW → ASSIGNED` (chia), `ASSIGNED|CONTACTED → ASSIGNED` (chia lại cho người khác), `ASSIGNED|CONTACTED → NEW` (bỏ chia), `ASSIGNED → CONTACTED` (đã gọi được), `NEW|ASSIGNED|CONTACTED → CANCELLED`. Quản lý sửa được đơn ở `NEW`, `ASSIGNED`, `CONTACTED`.
- **Rationale**: Khớp FR-002, FR-003, FR-014, FR-017. Phase 2 khóa sửa khi không còn `NEW`; Phase 3 mở rộng vì đơn đã chia vẫn cần sửa giờ, địa chỉ.

## R6. Ghi liên hệ khi mất mạng, không trùng

- **Decision**: App tạo `clientId` (UUID v4) cho mỗi lần ghi liên hệ, lưu vào hàng đợi Hive, gửi lại tới khi máy chủ trả 200 hoặc lỗi không thể thử lại (404 đơn không còn của mình, 409 đơn đã hủy). Máy chủ có ràng buộc duy nhất `(clientId)`; gửi lại cùng `clientId` trả về bản ghi cũ với 200.
- **Rationale**: Đáp ứng nguyên tắc V và FR-015 với ít phần chuyển động nhất.
- **Alternatives**: Khóa chống trùng theo nội dung, sai khi ghi hai lần chưa gọi được giống nhau.

## R7. Bản sao đơn trên app nhân viên

- **Decision**: Lưu phản hồi `GET /me/orders` dạng JSON trong một box Hive riêng không cần adapter, kèm thời điểm tải. Mở app: hiện bản sao ngay, rồi tải mới. Đăng xuất: xóa box đơn và hàng đợi liên hệ.
- **Rationale**: Không phải viết adapter Hive cho model mới, đổi trường không cần migration trên máy. Đơn mỗi người vài chục, JSON là đủ.
- **Alternatives**: Adapter Hive có kiểu, nhiều code sinh ra và phải lo đổi phiên bản.

## R8. App nhân viên nhận thông báo

- **Decision**: `firebase_core` 5.1.0 và `firebase_messaging` 17.0.1. Thông báo gửi dạng `notification` + `data` để Android tự hiện khi app đóng. App đang mở thì hiện băng thông báo trong app và tải lại đơn. Bấm thông báo đọc `data.route` (`orders?date=YYYY-MM-DD` hoặc `order/<id>`) để mở đúng màn. Chỉ khởi tạo Firebase khi có `google-services.json`; thiếu thì app chạy không có thông báo đẩy.
- **Rationale**: Hai gói chính thức do Firebase duy trì, hợp Flutter 3.38. Không cần `flutter_local_notifications` vì không tự lên lịch thông báo ở phase này.
- **Alternatives**: Thêm `flutter_local_notifications` để hiện thông báo hệ thống cả khi app đang mở, để dành cho Phase 5 khi có cảnh báo trễ.

## R9. Chức năng cục bộ cũ của app nhân viên

- **Decision**: Theo FR-018, bỏ tab Thu nhập, nút thêm đơn, thanh bắt đầu/kết thúc ca và phần hoàn thành đơn khỏi giao diện. Màn danh sách và chi tiết đơn được làm mới trên dữ liệu máy chủ trong `features/assigned_orders/`. Code cục bộ không còn được gọi (`features/orders`, `features/income`, `data/`, `core/utils/fee_calculator.dart`) được xóa trong phase này; Phase 5, 6 viết lại trên máy chủ.
- **Rationale**: Chuẩn cấu trúc mục 1 (không để code thừa) và mục 9 (phần đóng băng được xóa khi bị thay). Giữ lại code chết khiến người sau tưởng còn dùng.
- **Alternatives**: Giữ code cục bộ nhưng không nối vào giao diện, vi phạm chuẩn cấu trúc. Quy tắc tính tiền cũ được ghi lại trong `research.md` của Phase 6 khi tới lúc, lịch sử git vẫn giữ.
