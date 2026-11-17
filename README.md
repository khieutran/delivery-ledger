# Sổ Giao Hàng

Monorepo gồm app nhân viên (`apps/mobile`), trang quản lý (`apps/admin`), package dùng chung (`packages/core`) và backend NestJS (`backend`). Đã có đăng nhập và phân quyền, gói và bảng giá, nhận đơn (nhập tay, dán tin nhắn, Excel), chia đơn cho nhân viên, nhân viên nhận đơn, gọi khách, từ chối đơn, thông báo đẩy, tuyến giao trong ngày có chỉ đường từng chặng, chạy chuyến giao (xuất phát, tới nơi, km GPS, ảnh, cảnh báo trễ), và lịch làm việc theo tuần (nhân viên đăng ký ca, chia đơn theo lịch).

## Công cụ cần có

- Docker Engine hoặc Docker Desktop đang chạy, kèm Docker Compose v2 và `make`.
- Node.js **24.18.0** và npm; phiên bản được ghi trong `.tool-versions`.
- Flutter **3.38.10** đặt tại `$HOME/flutter-3.38.10` (không dùng `$HOME/flutter`).
- Gitleaks **8.30.1** để chạy `make check`.
- Để chạy app: Android SDK với máy ảo `Pixel_6`, `adb`, và Chrome cho trang quản lý.

Nếu chưa có Flutter, cài riêng bằng `git clone --depth 1 --branch 3.38.10 https://github.com/flutter/flutter.git "$HOME/flutter-3.38.10"`, rồi kiểm tra bằng `"$HOME/flutter-3.38.10/bin/flutter" doctor`. Trên macOS 13 Intel, các bản Flutter đã thử từ 3.41.9 trở lên yêu cầu macOS 14; 3.38.10 đã được build thử cho Android.

## Backend và dữ liệu giả

Từ thư mục gốc của bản clone:

```sh
cp backend/.env.example backend/.env
make up
curl -i http://localhost:3000/health
make seed
```

`/health` trả HTTP 200 với `status: ok` và `database: up` khi backend và PostgreSQL sẵn sàng. `make seed` nạp một quản lý và một nhân viên **giả**, chạy lại không tạo trùng. Seed từ chối chạy khi `APP_ENV=production`. `make down` dừng stack và giữ Docker volume dữ liệu. Muốn chạy riêng test backend: `make test-backend`; lệnh này tự chuẩn bị PostgreSQL test và dừng container test sau khi xong.

Nếu cổng 3000 trên máy đang bận, sửa `HOST_PORT` trong `backend/.env`, ví dụ `HOST_PORT=33000`, rồi chạy `make up`. `PORT` vẫn là cổng **bên trong** container. Khi đổi `HOST_PORT`, dùng cùng cổng mới trong URL của admin và app nhân viên.

## Tài khoản mẫu

`make seed` tạo hai tài khoản giả, cùng mật khẩu `123456`:

| Vai trò | Số điện thoại | Dùng ở |
|---|---|---|
| Quản lý | `0900000001` | Trang quản lý |
| Nhân viên giao | `0900000002` | App nhân viên |

Quản lý tạo nhân viên ở mục **Nhân viên** trên trang quản lý. Mật khẩu tạm chỉ hiện một lần, nhân viên phải đổi ở lần đăng nhập đầu.

Quản lý quên mật khẩu thì chạy lệnh sau khi backend đang chạy, lệnh in ra mật khẩu tạm:

```sh
make reset-admin-password PHONE=0900000001
```

## Trang quản lý

Sau khi backend đã chạy, mở terminal khác:

```sh
cd apps/admin
"$HOME/flutter-3.38.10/bin/flutter" run -d web-server --web-port=8090 --dart-define=API_BASE_URL=http://localhost:3000
```

Mở `http://localhost:8090` bằng Chrome. Trang hiện trạng thái kết nối và phiên bản backend. Cổng 8080 không dùng cho dự án này.

## App nhân viên trên máy ảo Android

Đưa thư mục `emulator` và `platform-tools` của Android SDK vào `PATH` (trên macOS mặc định ở `$HOME/Library/Android/sdk/`). Khởi động đúng máy ảo `Pixel_6` trong terminal riêng:

```sh
emulator -avd Pixel_6 -no-snapshot-load -no-snapshot-save -no-audio -no-boot-anim -gpu host
```

Sau khi máy ảo sẵn sàng, từ terminal khác:

```sh
cd apps/mobile
"$HOME/flutter-3.38.10/bin/flutter" build apk --debug --dart-define=API_BASE_URL=http://10.0.2.2:3000
adb -s emulator-5554 install -r build/app/outputs/flutter-apk/app-debug.apk
adb -s emulator-5554 shell am start -n com.tvkhieu98.sogiaohang/.MainActivity
adb -s emulator-5554 shell dumpsys window | grep mCurrentFocus
```

Trong app, mở màn hình kiểm tra kết nối để xem trạng thái và phiên bản backend. `10.0.2.2` là địa chỉ máy chủ nhìn từ Android Emulator. Khi dùng `HOST_PORT` khác, thay `3000` trong `API_BASE_URL` tương ứng.

## App nhân viên trên điện thoại thật

Điện thoại cùng wifi với máy chạy backend. Lấy IP của máy (`ipconfig getifaddr en0` trên macOS) rồi build bản thật:

```sh
make apk HOST=192.168.1.10          # bản thật → ~/Downloads/so-giao-hang.apk
make apk-profile HOST=192.168.1.10  # bản đo → ~/Downloads/so-giao-hang-profile.apk
```

Bản thật ký bằng khóa gỡ lỗi nên cài đè được lên bản đang có. IP của máy đổi thì build lại với IP mới. Bản thật và bản đo **tạm thời** cho dùng `http` để nói chuyện với backend trong mạng nhà; phải chặn lại trước khi phát hành (`docs/master-plan.md`, mục Rủi ro).

Đừng dùng bản gỡ lỗi (`--debug`) để đánh giá độ mượt: bản đó chậm hơn bản thật nhiều lần.

### Đo độ mượt khi vuốt

Nối điện thoại qua `adb` (bật Gỡ lỗi USB trong Tùy chọn nhà phát triển; máy Xiaomi bật thêm "Gỡ lỗi USB (Cài đặt bảo mật)"), kiểm tra bằng `adb devices`. Tạo dữ liệu giả cho một tài khoản nhân viên thử rồi đo:

```sh
ADMIN_PHONE=0900000001 ADMIN_PASSWORD_FILE=<file> COURIER_PASSWORD_FILE=<file> scripts/seed-perf-orders.sh <số nhân viên>
make perf HOST=<ip> PHONE=<số nhân viên> PASSWORD_FILE=<file> [DEVICE=<id trong adb devices>]
```

Lệnh đo vuốt 10 giây mỗi tab bằng bản đo và in số khung trễ, thời gian dựng và vẽ (`scripts/perf-summary.mjs`). Mật khẩu chỉ đọc từ file, không ghi vào repo. Kết quả các lần đo nằm trong `specs/010-ui-polish/verification.md`.

## Kiểm tra toàn repo

Từ thư mục gốc:

```sh
make check
```

Lệnh này quét bí mật trong toàn bộ lịch sử git, phân tích tĩnh và chạy test của cả ba gói Dart, lint và build backend, rồi chạy test backend với PostgreSQL thật. Cuối lệnh có tổng kết từng phần; lỗi hoặc warning (trừ info của Flutter analyzer) làm lệnh thất bại. `make check` không cần `backend/.env` vì test dùng giá trị **giả** trong `backend/.env.example`.

Chi tiết kiểm chứng Phase 0 nằm trong `specs/001-monorepo-foundation/verification.md`.

## Đóng góp code

Cấu trúc thư mục và cách đặt tên theo [docs/structure-standard.md](docs/structure-standard.md).

## Nhập đơn từ Excel

Trang quản lý, mục Đơn hàng, nút Nhập Excel. File theo mẫu `specs/005-order-intake/don-hang-mau.xlsx`, tối đa 500 dòng. Sau khi thêm plugin cho web, build sạch bằng cách xóa `apps/admin/.dart_tool/flutter_build`.

## Chia đơn và thông báo đẩy

Quản lý chia đơn từ thanh "Đã chọn N đơn" trên mục Đơn hàng. Nhân viên thấy đơn ở tab Chờ liên hệ của app, gọi khách, ghi kết quả (ghi được cả khi mất mạng) hoặc từ chối kèm lý do; đơn bị từ chối hiện dấu "Bị trả về" trên trang quản lý.

Thông báo đẩy dùng Firebase Cloud Messaging. Hai file cấu hình chỉ nằm trên máy, không có trong git:

| File | Đặt ở | Lấy từ |
|---|---|---|
| Khóa service account | `backend/secrets/firebase-service-account.json` | Firebase console → Project settings → Service accounts → Generate new private key |
| Cấu hình app Android | `apps/mobile/android/app/google-services.json` | Firebase console → app Android `com.tvkhieu98.sogiaohang` |

Không có khóa thì backend tự dùng bộ gửi giả (`PUSH_DRIVER=fake`), chỉ ghi lại thông báo vào bảng `notifications`; không có `google-services.json` thì app vẫn build và chạy, chỉ không nhận thông báo. Chi tiết kiểm chứng ở `specs/006-order-assignment/verification.md`.

## Tuyến giao trong ngày

Quản lý nhập tên, địa chỉ công ty và ngưỡng cảnh báo sát giờ (15–240 phút, mặc định 60) ở mục Cài đặt của trang quản lý. Địa chỉ công ty là điểm đi của chặng đầu mọi tuyến.

Thanh đáy của app có ba tab: **Giao Hàng**, **Thu nhập**, **Khác**. Màn Giao Hàng có hai tab: **Giao hàng** (bên trái, mở mặc định, chỉ đơn hôm nay) và **Chờ liên hệ** (bên phải). Ba số trên đầu đổi theo tab: Chờ giao · Đã giao · Trễ, hoặc Chờ liên hệ · Đã liên hệ · Chưa gọi được. Kéo danh sách xuống để làm mới; app tự tải lại mỗi 2 phút khi đang mở, thử lại mỗi 10 giây khi mất mạng.

- **Chờ liên hệ:** mỗi thẻ có icon gọi, Chỉ đường (từ đơn cuối đã nhận trong ngày đó, chưa có thì từ công ty), Từ chối và Đã liên hệ. Bấm Đã liên hệ thì đơn nối vào cuối tuyến ngày đó (ghi được cả khi mất mạng). Đầu tab có ô **Tuyến ngày mai** (số đơn, trạng thái chốt, Chốt tuyến, Xem tuyến) và một dòng cho mỗi ngày sau. Màn **Xem tuyến** cho giữ lâu rồi kéo để sắp xếp, hiện cảnh báo "Sát giờ", "Sai thứ tự giờ" (kèm Từ chối có lý do gợi ý) và Chốt tuyến; tuyến tự chuyển "Cần chốt lại" kèm lý do khi có đơn mới, đơn rời đi hoặc đổi giờ, địa chỉ.
- **Giao hàng:** hai mục có tiêu đề nhỏ kèm số đơn, bấm để mở hoặc thu gọn: **Đang giao** (mở sẵn) và **Đã giao** (thu gọn sẵn, kèm tổng công); mỗi lần mở app lại về mặc định. Giao hết thì hiện ô "Đã giao hết đơn hôm nay" dẫn sang tab Thu nhập. Thẻ ba tầng (thông tin và giờ có mặt; trạng thái; hàng nút Gọi · Chỉ đường · Xuất phát hoặc Tới nơi), màu theo trạng thái chờ giao, đang giao, đã giao. Gần trễ thì cả thẻ chớp vàng "Gần trễ · Còn N phút", trễ thì chớp đỏ "Trễ giờ · Trễ N phút" (máy bật giảm chuyển động thì không chớp). Bấm thẻ mở chi tiết đơn; giữ lâu rồi kéo để đổi thứ tự trong ngày (chi tiết đơn có Đưa lên trước, Đưa xuống sau), mất mạng vẫn đổi được. Cả tuyến nằm cạnh dòng ngày, quá 8 điểm dừng thì chia phần.

Quản lý xem tuyến từng nhân viên bằng nút Xem tuyến ở mục Nhân viên.

Chỉ đường dùng Google Maps URLs, không cần khóa API và không tốn phí. Chi tiết kiểm chứng ở `specs/007-daily-route/verification.md` và `specs/009-courier-home/verification.md`.

## Chạy chuyến giao

Ở tab Giao hàng, nhân viên bấm **Xuất phát** (đơn chưa tới đầu tiên có nút nền xanh), đi theo Chỉ đường, tới nơi bấm **Tới nơi**, chụp một ảnh và xác nhận số km. Mỗi lúc chỉ chạy một đơn; bấm nhầm thì **Hủy xuất phát** trong chi tiết đơn.

- Km tính bằng GPS: app chỉ ghi vị trí từ lúc Xuất phát tới lúc Tới nơi, luôn có thông báo "Đang chạy đơn" trên máy, không xin quyền vị trí nền. Nhân viên sửa km được trong ngày giao, quản lý sửa bất kỳ lúc nào kèm lý do; hệ thống giữ cả số GPS gốc.
- Mất mạng vẫn chạy đơn được: thao tác nằm trong hàng chờ trên máy, có mạng thì tự gửi, không trùng.
- Cảnh báo trễ: còn N phút (mục Cài đặt, mặc định 30) tới giờ hẹn mà chưa tới thì máy nhân viên nhắc, kể cả khi app tắt; trang quản lý hiện Sắp trễ, Trễ, Tới trễ N phút và có bộ lọc Chạy đơn.
- Trang quản lý xem giờ xuất phát, giờ tới, km, ảnh tới nơi và vị trí chụp trong tuyến của từng nhân viên.
- Điểm vị trí chi tiết giữ 30 ngày, ảnh giữ 12 tháng rồi tự xóa. Ảnh nằm trong Docker volume `uploads` (`UPLOAD_DIR`), không vào git.
- Thử trên máy ảo: `scripts/emulator-route.sh 2000` giả lập đi 2 km. Chi tiết kiểm chứng ở `specs/008-delivery-run/verification.md`.

## Hoàn thành đơn, ca làm và đối soát

Sau **Tới nơi**, nhân viên chụp đủ ảnh báo cáo **Trước**, **Sau**, **Toàn cảnh** (3 tới 5 ảnh) rồi ghi thanh toán: tiền mặt (điền sẵn số còn phải thu = giá − cọc; lệch thì phải ghi lý do), chuyển khoản (app vẽ mã VietQR đúng số tiền, nội dung là mã đơn, chụp ảnh chuyển khoản) hoặc không thu thêm khi khách đã trả đủ. Không có tiền tip.

- Công giao do máy chủ tính theo bảng giá có ngày hiệu lực (mặc định: đơn đầu tuyến trong ngày 120.000đ, đơn sau 100.000đ, 15 km đầu miễn phí, quá thì 5.000đ/km). Đơn đã hoàn thành giữ nguyên số tiền và mức giá đã áp dụng.
- **Chốt ca** chỉ có ở tab **Thu nhập** > Ngày: khối Ca đang mở hiện tiền mặt đã nhận, tiền công, tiền phải nộp (âm thì ghi "Công ty trả bạn"). Còn đơn đang giao hoặc mất mạng thì chưa chốt được.
- Tab **Thu nhập** có hai tab con. **Ngày**: công của ngày, đơn hoàn thành kèm công từng đơn, ca đã chốt, lùi/tiến ngày. **Tháng**: tổng công, ngày làm, số đơn, phí đơn, phí km, lịch tháng (ngày đã chốt ca tô tròn xanh, ngày chỉ có đơn chờ chốt viền nét đứt; bấm ngày để xem chi tiết) và danh sách ca đã chốt kèm Chờ đối soát / Đã đối soát. Chỉ đơn trong ca đã chốt mới cộng vào tháng; đơn chưa chốt nằm ở ô "Chờ chốt ca". Không thống kê tiền mặt hay chuyển khoản theo tháng. Mất mạng thì hiện số đã tải gần nhất kèm giờ. Chi tiết kiểm chứng ở `specs/012-courier-income/verification.md`.
- Trang quản lý, mục **Đối soát**: lọc đơn hoàn thành chưa đối soát theo nhân viên và ngày, tick các đơn rồi tạo một phiếu (máy chủ cộng tổng; xác nhận đã đối chiếu chuyển khoản với sao kê; ghi chú khi tiền thực nhận lệch). Có danh sách phiếu và danh sách ca.
- Mục **Cài đặt**: tài khoản nhận tiền (ngân hàng hỗ trợ VietQR, xem trước mã mẫu 10.000đ) và bảng giá công giao (mức hiện tại, lịch sử, thêm mức mới từ hôm nay trở đi).
- Mất mạng vẫn hoàn thành đơn được: ảnh và thanh toán nằm trên máy, có mạng thì tự gửi, không trùng.
- `make seed` cài sẵn tài khoản nhận tiền giả (Vietcombank 0123456789, CONG TY MAU) nếu chưa có. Chi tiết kiểm chứng ở `specs/011-order-completion/verification.md`.

## Gói, mẫu bày trí, thông báo và thông tin công ty (Phase 9)

- **Hàng chuẩn của gói**: trang quản lý, mục **Bảng giá**, hộp sửa gói có bảng hàng chuẩn (tối đa 40 món, kéo ⋮⋮ để sắp thứ tự). Tạo đơn (nhập tay, dán tin nhắn, nhập Excel) lấy hàng hóa từ gói; máy chủ chụp lại hàng chuẩn lúc tạo đơn. Đơn thêm, bớt, đổi so với chuẩn thì trang quản lý và app nhân viên đều có nhãn "thêm", "bớt", "đổi từ …". Sửa hàng chuẩn sau đó không làm đổi đơn đã tạo.
- **Mẫu bày trí** chỉ còn ảnh và cách bày, hàng hóa nằm ở gói. Hộp sửa mẫu có "Ảnh mẫu (N/6)" (JPEG, PNG tối đa 3 MB/ảnh, xóa, kéo đổi thứ tự) và "Cách bày (N/20 bước)" (Enter ở bước cuối là thêm bước mới). Chọn mẫu khi tạo đơn không còn điền hàng hóa.
- **Thông báo**: trang quản lý có mục **Thông báo** ở thanh trái. Đăng là mọi nhân viên đang hoạt động nhận thông báo đẩy; sửa không gửi lại; gỡ thì nhân viên không còn thấy.
- **Số điện thoại công ty**: mục **Cài đặt**, ô "Số điện thoại công ty" (10 chữ số, bắt đầu bằng 0; để trống được).
- App nhân viên, tab **Khác** có thêm **Thông báo** (số chưa đọc, cũng hiện trên nút tab Khác), **Gói và mẫu** (tìm không dấu) và **Công ty** (bấm Gọi, Chỉ đường). Chi tiết đơn có dòng **Gói** (mở hàng chuẩn của đơn) và **Mẫu bày trí** (ảnh, cách bày). Mất mạng vẫn xem được bản đã tải gần nhất; thông báo mở khi mất mạng được đánh dấu đã đọc khi có mạng lại.
- `make seed` thêm hàng chuẩn giả cho các gói và thông tin công ty giả (Công ty Mẫu, 0900000100) nếu còn trống. Chi tiết kiểm chứng ở `specs/013-company-info/verification.md`.

## Lịch làm việc theo tuần (Phase 8)

- **Nhân viên đăng ký**: app nhân viên, tab **Khác** → **Lịch làm việc**. Hai tab Tuần này / Tuần sau (tuần bắt đầu thứ Hai), mỗi ngày chọn Ca sáng, Ca chiều và ghi chú, bấm **Gửi** là có hiệu lực ngay, không cần quản lý duyệt. Chủ nhật mở thẳng Tuần sau. Mất mạng vẫn xem được bản đã tải gần nhất, gửi thì cần có mạng.
- **Quy tắc khóa**: mỗi ngày khóa lúc 12:00 hôm trước theo giờ Việt Nam (tính ở máy chủ). Ngày đã khóa chỉ quản lý sửa được. Ca đã có đơn đang giao thì không bỏ được (cả nhân viên lẫn quản lý), phải chia lại đơn trước. Ca của đơn tính theo giờ có mặt: trước 12:00 là ca sáng, còn lại ca chiều; đơn không có giờ cần ít nhất một ca trong ngày.
- **Quản lý xem và sửa**: trang quản lý, mục **Lịch làm việc** ở thanh trái. Hàng 7 ngày với số người mỗi ca (ca không ai tô đỏ), danh sách người chưa đăng ký; bấm một ngày để xem ai làm ca nào, ghi chú, đơn trong ca và sửa từng người. **Điền nhanh** đặt đủ hai ca cả tuần cho một nhân viên. Mỗi lần sửa được ghi lại (trước, sau, người sửa).
- **Chặn chia đơn theo lịch**: hộp chia đơn có nhãn lịch từng người ("Có lịch", "Thiếu lịch · Không đăng ký ca chiều 20/11", "Chưa đăng ký tuần này"); người không đủ lịch bị làm mờ, không chọn được. Máy chủ cũng chặn chia, chia lại và đổi ngày giờ của đơn đã chia khi lệch lịch (409 `SCHEDULE_CONFLICT`).
- **Nhắc và thông báo**: Chủ nhật từ 08:00 (giờ Việt Nam) nhân viên đang hoạt động chưa gửi lịch tuần sau nhận thông báo "Đăng ký lịch tuần sau"; mỗi tuần nhắc một lần, khởi động lại máy chủ không gửi trùng, máy chủ bật muộn trước 12:00 vẫn nhắc bù. Quản lý sửa hoặc điền lịch thì nhân viên nhận "Lịch làm việc đã được điều chỉnh"; bấm thông báo mở đúng tuần. Đặt `SCHEDULE_REMINDERS=off` để tắt nhắc (máy chủ e2e mặc định tắt).
- `make seed` cho nhân viên mẫu lịch tuần này (thứ Hai tới thứ Bảy đủ hai ca), tuần sau để trống; chạy lại không ghi đè lịch đã sửa. Chi tiết kiểm chứng ở `specs/014-work-schedule/verification.md`.
