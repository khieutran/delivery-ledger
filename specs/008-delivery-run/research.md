# Research: Phase 5 chạy chuyến giao thật

## R1. Ghi vị trí khi đang chạy đơn

- **Decision**: `geolocator` 14.x, luồng vị trí với `AndroidSettings` (độ chính xác cao, `distanceFilter` 10 m, `intervalDuration` 5 giây) và `foregroundNotificationConfig` để Android chạy dịch vụ nền có thông báo thường trực "Đang chạy đơn <mã> · đang ghi quãng đường". Chỉ mở luồng khi có lượt chạy đang mở, đóng ngay khi Tới nơi, Hủy xuất phát hoặc đơn bị lấy lại. Chỉ xin quyền vị trí khi dùng app (`ACCESS_FINE_LOCATION`) cùng `FOREGROUND_SERVICE_LOCATION`, không xin quyền vị trí nền (`ACCESS_BACKGROUND_LOCATION`).
- **Rationale**: Dịch vụ nền có thông báo cho phép ghi tiếp khi nhân viên chuyển sang Google Maps mà không cần quyền vị trí nền, đúng nguyên tắc VII (chỉ khi đang chạy đơn, có thông báo rõ). Thư viện phổ biến, hỗ trợ Android 14 trở lên.
- **Alternatives**: `location` (ít cấu hình dịch vụ nền hơn); `flutter_background_geolocation` (mạnh nhưng trả phí bản Android release); tự viết kênh nền Android (tốn công, khó test).
- **Khi app bị tắt hoặc máy khởi động lại**: lượt chạy và các điểm đã ghi nằm trong Hive; mở app lại thì thấy lượt chạy đang mở và mở lại luồng vị trí. Đoạn đường lúc app tắt không ghi được và sẽ bị đánh dấu "GPS gián đoạn" (spec, mục Edge Cases).

## R2. Tính km từ các điểm

- **Decision**: Hàm thuần `measureTrack(points)` ở app nhân viên: bỏ điểm có độ chính xác kém hơn 50 m; bỏ điểm mà tốc độ suy ra từ điểm hợp lệ trước đó vượt 120 km/h; cộng khoảng cách haversine giữa các điểm hợp lệ liên tiếp; khoảng trống giữa hai điểm hợp lệ trên 2 phút mà vị trí dời xa hơn 200 m thì gắn trạng thái `GAP` (vẫn cộng đường thẳng nếu tốc độ hợp lệ). Máy chỉ ghi điểm khi đi được 10 m nên đứng yên lâu (chờ đèn, chờ khách) không có điểm mới mà không mất đoạn đường nào; chạy thử trên máy ảo thấy lỗi gắn `GAP` nhầm trong trường hợp này nên thêm điều kiện 200 m. Kết quả lưu bằng số nguyên mét, hiện ra làm tròn 0,1 km.
- **Rationale**: Tính được ngay trên máy khi mất mạng (nhân viên xác nhận km lúc Tới nơi). Lưu mét để tránh số thập phân; phụ phí km ở Phase 6 do server tính từ số mét này (nguyên tắc III). Chỉ app dùng nên đặt trong app, không đưa vào `packages/core`.
- **Alternatives**: Server tính lại từ điểm (trùng logic, mà nhân viên vẫn được sửa km); gọi dịch vụ khớp đường (map matching, trả phí).

## R3. Chụp ảnh tới nơi

- **Decision**: `image_picker` 1.2.x với `ImageSource.camera` (không cho chọn thư viện ảnh), `maxWidth` 1600, `imageQuality` 70. Vị trí chụp lấy bằng một lần đọc vị trí của `geolocator` ngay khi chụp xong, không dựa vào EXIF.
- **Rationale**: Mở máy ảnh của hệ thống là cách gọn và ổn định; ảnh khoảng 200–500 KB. EXIF vị trí thường bị máy ảnh hoặc thư viện bỏ đi nên đọc vị trí riêng.
- **Alternatives**: `camera` (tự dựng giao diện máy ảnh, nhiều việc hơn mà không thêm giá trị ở phase này).
- **Quyền**: không khai báo `CAMERA` trong manifest. App mở máy ảnh của hệ thống nên không cần quyền này; nếu khai báo mà chưa được cấp thì Android chặn mở máy ảnh (sửa trong lúc làm T001–T019).

## R4. Gửi ảnh và lưu ảnh ở máy chủ

- **Decision**: Ảnh gửi kèm yêu cầu Tới nơi dưới dạng base64 trong JSON (dưới giới hạn 2 MB hiện có của backend). Máy chủ ghi file vào thư mục `UPLOAD_DIR` (Docker volume `uploads`, ngoài git), lưu tên file trong bảng `run_photos`; trả ảnh qua `GET /runs/:id/photo` có kiểm quyền. Không thêm thư viện.
- **Rationale**: `ApiClient` hiện chỉ gửi JSON và hàng chờ trên máy lưu được cả yêu cầu; một yêu cầu gồm ảnh, km và giờ tới nên không tạo trạng thái nửa vời khi mất mạng. Lưu file trên đĩa của VM đủ cho quy mô hiện tại.
- **Alternatives**: Tải lên multipart (phải sửa `ApiClient` và hàng chờ); lưu ảnh trong cơ sở dữ liệu (bảng phình to, sao lưu nặng); kho đối tượng đám mây (thêm dịch vụ, chi phí).

## R5. Hàng chờ khi mất mạng

- **Decision**: `RunQueue` trong Hive, mỗi thao tác (`start`, `points`, `arrive`, `cancel`, `km`) có `clientId`, gửi lần lượt theo thứ tự, giống `ContactQueue` của Phase 3. Lượt chạy có id do app sinh (UUID) nên máy chủ nhận lại cùng thao tác thì trả kết quả cũ (idempotent). Điểm vị trí gửi theo lô có `seq` tăng dần, khóa chính `(run_id, seq)` nên gửi trùng không ghi trùng. Khi có mạng, điểm được gửi mỗi phút để quản lý hủy giữa chừng vẫn còn quãng đường đã ghi.
- **Rationale**: Đáp ứng nguyên tắc V và FR-009; cùng cách làm đã chạy tốt ở Phase 3.

## R6. Nhắc trễ trên máy

- **Decision**: `flutter_local_notifications` 22.3.x với `zonedSchedule` và `timezone` 0.11.x, múi giờ cố định `Asia/Ho_Chi_Minh`. Mỗi lần tải đơn, app hủy các nhắc cũ và đặt lại cho mọi đơn đang giữ chưa Tới nơi có giờ hẹn ở tương lai, mốc là giờ hẹn trừ ngưỡng. Xin quyền thông báo. Không tự mở trang Cài đặt xin báo thức chính xác (`SCHEDULE_EXACT_ALARM`): chạy thử thấy app nhảy sang Cài đặt ngay lúc mở mà không giải thích. Máy đã cho báo thức chính xác thì nhắc đúng phút, chưa cho thì dùng chế độ gần đúng (Android có thể nhắc trễ vài phút); ghi rõ trong verification.
- **Rationale**: Nhắc phải hiện cả khi app tắt hoặc mất mạng (FR-011, SC-003) nên phải đặt trên máy, không dựa vào thông báo đẩy. Bản 22.3.3 đã ra hơn 2 tuần; bản 23.0.0 mới ra 2026-11-06 nên chưa dùng.
- **Alternatives**: Thông báo đẩy từ máy chủ theo lịch (cần mạng, cần bộ hẹn giờ phía máy chủ); `android_alarm_manager_plus` (chỉ Android, phải tự hiện thông báo).

## R7. Trạng thái trễ trên trang quản lý

- **Decision**: Máy chủ tính khi đọc: đơn có giờ hẹn, chưa Tới nơi, giờ hiện tại (giờ Việt Nam) từ giờ hẹn trừ ngưỡng tới giờ hẹn là `SOON`, sau giờ hẹn là `LATE`; đơn đã tới thì `arrivedLateMinutes` là số phút tới sau giờ hẹn (nếu có). Lọc `late=1` trên `GET /orders` dùng cùng điều kiện trong SQL.
- **Rationale**: Không cần tác vụ chạy định kỳ; luôn đúng theo giờ hiện tại và ngưỡng mới nhất.

## R8. Xóa dữ liệu hết hạn

- **Decision**: Dịch vụ `RetentionService` chạy lúc máy chủ khởi động và mỗi 24 giờ (`setInterval`, không thêm thư viện): xóa `run_points` cũ hơn 30 ngày; xóa file ảnh và dòng `run_photos` cũ hơn 12 tháng. Lượt chạy vẫn giữ km và các mốc giờ.
- **Rationale**: Nguyên tắc VII yêu cầu thời hạn lưu giữ; quy mô nhỏ nên một vòng lặp đơn giản là đủ.
- **Alternatives**: `@nestjs/schedule` (thêm thư viện cho một việc); cron của VM (phải cấu hình ngoài code).

## R9. Đơn đang chạy khi quản lý thay đổi

- **Decision**: Chia lại, bỏ chia hoặc hủy đơn `ON_THE_WAY` thì máy chủ đóng lượt chạy với `cancel_reason` tương ứng trong cùng giao dịch và thông báo đẩy như Phase 3; app nhận thông báo hoặc lần tải kế tiếp thì dừng ghi vị trí. Đơn `ARRIVED` không chia lại hay bỏ chia được (409), vẫn hủy được. Nhân viên không từ chối được đơn đang chạy hoặc đã tới; muốn trả thì Hủy xuất phát trước.

## R10. Kiểm trên máy ảo

- **Decision**: Giả lập đường đi bằng script gửi chuỗi tọa độ qua `adb emu geo fix <kinh độ> <vĩ độ>` mỗi 3 giây dọc một tuyến phố có độ dài biết trước. Máy thật kiểm ở cuối phase với APK debug trỏ vào địa chỉ của Mac trong mạng nhà; ra đường thì app chạy ở chế độ mất mạng và đồng bộ khi về.
