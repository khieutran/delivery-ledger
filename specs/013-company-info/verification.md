# Verification: Tra cứu gói, mẫu bày trí, công ty và thông báo công ty (Phase 9)

## T001 - Trước khi sửa code (2026-11-14)

Nhánh `013-company-info` nằm trên `main` tại `b722dde` (đã merge Phase 012, PR #10). `make check` 6 phần đạt (secrets, pub, mobile, admin, core, backend; backend 476 test) trước khi viết code Phase 9.

## T021: US1 (hàng chuẩn của gói và nhãn thêm, bớt, đổi) - trang quản lý bản release và máy ảo (2026-11-14)

Chuẩn bị:
- `make up` áp hai migration mới lên DB dev, rồi `make seed` nạp hàng chuẩn giả cho 7 gói (3–7 món).
- Trang quản lý bản release ở cổng 8090; máy ảo Pixel_6 khởi động lạnh, bản release trỏ `10.0.2.2`, tài khoản thử `0900000021`.
- Mật khẩu quản lý dev được đặt lại bằng `make reset-admin-password` (thư mục tạm bị dọn mất file cũ); mật khẩu chỉ ghi vào file, không in ra.

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| Danh sách gói | Mỗi gói ghi "N món chuẩn" | `screens/web-catalog-standard-count.png` |
| Hộp sửa gói | "Hàng chuẩn (3/40)", có tay nắm ⋮⋮ kéo đổi thứ tự | `screens/web-package-standard-items.png` |
| Tạo đơn DH000147 (Gói 1: Trái cây 2 mâm, thêm Xôi gấc, bớt Hoa cúng) | Máy chủ trả "thêm 1, bớt 1, đổi 1" | — |
| Form sửa đơn trên trang quản lý | Tóm tắt "Gói 1 · thêm 1, bớt 1, đổi 1"; nhãn "đổi từ 1", "thêm"; Hoa cúng gạch ngang kèm "bớt" và "Hoàn lại"; nút "Về đúng chuẩn gói" | `screens/web-order-item-diff.png` |
| App nhân viên, chi tiết đơn | Tóm tắt, nhãn "đổi từ 1", "thêm", Hoa cúng gạch ngang kèm "bớt", đúng bản mẫu | `screens/app-order-item-diff.png` |
| Sửa hàng chuẩn Gói 1 thành "Bánh bao" | DH000147 vẫn so với bản chụp cũ (Trái cây, Hoa cúng, Nhang đèn); đã trả Gói 1 về | — |
| Đơn tạo trước phase này (DH000140) | `itemDiff = null`, không có nhãn | — |

Lỗi tìm thấy khi xem trang thật và đã sửa: dòng có nhãn làm các ô hẹp lại nên cột Tên, ĐVT, SL không thẳng hàng giữa các dòng. `ItemsEditor` giờ chừa cùng bề rộng nhãn cho mọi dòng khi khung có so sánh.

Chưa kiểm trên trang thật ở bước này: dán tin nhắn và nhập Excel lấy hàng từ gói (đã có test widget và e2e `order-standard-items`), làm lại ở T055.

## T030: US2 (ảnh và cách bày của mẫu) - trang quản lý bản release và máy ảo (2026-11-14)

Chuẩn bị:
- `make up` dựng lại máy chủ với code US2; trang quản lý build lại bản release ở cổng 8090.
- APK release trỏ `10.0.2.2` build riêng cho máy ảo (không dùng `make apk` để không ghi đè `~/Downloads/so-giao-hang.apk` của điện thoại).
- Ảnh thử là ảnh giả tạo bằng ffmpeg (khối màu, chữ "Anh 1/2/3"); file 3,79 MB để thử giới hạn; file chữ đổi đuôi `.jpg`.
- Đơn demo DH000147 (bot `0900000021`) được gắn `templateId` của "Cúng xe mới" qua `PATCH /orders/:id`.

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| Tải 3 ảnh (2 JPEG, 1 PNG) cho "Cúng xe mới" | "Ảnh mẫu (3/6)", ảnh nhỏ đánh số | — |
| Ảnh 3,79 MB | "Ảnh quá 3 MB, chọn ảnh nhỏ hơn", không gửi lên máy chủ | — |
| File chữ đổi đuôi `.jpg` | Máy chủ trả `PHOTO_INVALID`, hiện "Ảnh phải là JPEG hoặc PNG" | `screens/web-template-photo-errors.png` |
| Nhập 5 bước | Bấm "Thêm bước" một lần, mỗi bước nhấn Enter là sang bước mới | — |
| Kéo ảnh 3 lên đầu, Lưu | Máy chủ lưu thứ tự mới; dòng mẫu ghi "3 ảnh · 5 bước" | — |
| Hộp sửa mẫu ở 1280×800 | Không tràn, cuộn được | `screens/web-template-dialog.png` |
| App, chi tiết DH000147 | Dòng "Mẫu bày trí · Cúng xe mới · Xem ảnh, cách bày ›" | `screens/app-order-template-row.png` |
| Màn mẫu | "Mẫu bày trí · 3 ảnh · 5 bước", ảnh 3 đứng đầu, "1/3", ảnh nhỏ, 5 bước đánh số | `screens/app-template.png` |
| SC-002: chạm tới lúc ảnh đầu hiện, có mạng, lần tải đầu | Quay màn hình, đọc `pts_time` từng khung: màn đổi lúc 5,513 s, ảnh đầu hiện lúc 5,953 s, khoảng 0,44 giây (≤ 2 giây) | — |
| Tắt wifi và dữ liệu, khởi động lạnh app, mở lại mẫu | Đủ 3 ảnh và 5 bước, dòng "Chưa có mạng · số liệu lúc 21:02" (giờ Việt Nam) | `screens/app-template-offline.png` |
| Bấm ảnh khi mất mạng | Mở toàn màn hình, phóng to được, nút "Đóng" quay lại | — |
| Ngưng mẫu ở máy chủ, mở lại trên app | Vẫn mở được từ đơn, tiêu đề ghi "· ngừng dùng"; đã bật lại mẫu | — |

Lỗi tìm thấy khi làm và đã sửa:
- Đơn của nhân viên không có `templateId`, nên dòng mẫu không biết mở mẫu nào. Đã thêm `packageId`, `templateId` vào `GET /me/orders` và `/me/orders/:id`, có test e2e, và ghi vào contracts/api.md.
- Hộp sửa mẫu làm mất dòng chữ nhỏ "Mẫu chỉ còn ảnh và cách bày." của bản đã duyệt. Đã trả lại dòng này, có test.
- Nhãn nổi "Tên mẫu" bị vùng cuộn cắt mép trên ở 1280×800. Đã thêm khoảng đệm trên.

Giao diện thay đổi so với trước: trong chi tiết đơn, dòng "Mẫu" chỉ có chữ được thay bằng dòng lối vào "Mẫu bày trí". Đơn không có `templateId` (đơn cũ) vẫn hiện dòng "Mẫu" chỉ có chữ như trước.

Chưa làm ở bước này: danh sách "Gói và mẫu" (US4). Kiểm "danh sách không còn mẫu đã ngưng" làm ở T045.

## T040: US3 (thông báo công ty) - trang quản lý bản release, máy chủ dev gửi FCM thật, máy ảo (2026-11-14)

Chuẩn bị: `make up`, trang quản lý và APK máy ảo build lại; bot `0900000021` đăng nhập trên máy ảo. Nội dung thông báo là dữ liệu giả.

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| Đăng "Từ 20/11 nhận hàng lúc 7:00" trên trang quản lý | Máy chủ tạo 5 dòng `ANNOUNCEMENT` (mọi nhân viên đang hoạt động). Bot: tạo 15:25:42.100 UTC, FCM nhận 15:25:42.994 (SENT). 4 tài khoản chưa đăng nhập máy nào: `FAILED · NO_DEVICE` như thiết kế | — |
| SC-004: từ lúc bấm Đăng tới lúc thông báo tới máy | Dưới 1 giây (giới hạn 1 phút) | — |
| App đang mở khi có thông báo | Mục Thông báo ở tab Khác và nút tab Khác hiện số "1" ngay | `screens/app-more-unread.png` |
| App chạy nền, đăng "Họp đầu tháng 1/12" | Khay thông báo có "Thông báo mới / Họp đầu tháng 1/12"; chạm vào mở thẳng màn đọc, giờ Việt Nam 22:26 | `screens/app-announcement-from-push.png` |
| Sửa nội dung thông báo thứ nhất | Trang quản lý ghi "· sửa 14/11/2026"; số dòng thông báo đẩy vẫn 10 (không gửi lại) | `screens/web-announcements.png` |
| Tắt wifi và dữ liệu, khởi động lạnh, mở Thông báo | Bản lưu kèm "Chưa có mạng · số liệu lúc 22:28", dòng "· đã sửa", "1 chưa đọc" | `screens/app-announcements-offline.png` |
| Mở thông báo khi mất mạng | Đọc đủ nội dung đã sửa, "đã sửa 14/11/2026"; khởi động lại vẫn mất mạng thì tab Khác hết số | — |
| Bật mạng, mở lại app | Máy chủ ghi `announcement_reads` lúc 15:30:18 (gửi từ hàng đợi) | — |
| Gỡ "Họp đầu tháng 1/12" (có hỏi lại) | App tải lại không còn thông báo đó, "0 chưa đọc" | — |

Lỗi tìm thấy khi làm và đã sửa:
- Màn danh sách thông báo gọi tải ngay trong `initState`, controller báo thay đổi giữa lúc đang vẽ (test bắt được). Đã dời việc tải sang sau khung đầu ở màn danh sách, màn đọc và HomeShell.
- Hợp đồng API ghi mã lỗi `INVALID_INPUT`; cả hệ thống dùng `VALIDATION_ERROR`. Đã sửa hợp đồng.

Giao diện thêm mới, không bỏ gì: khối "Thông báo" đứng trên khối Hồ sơ ở tab Khác; số đỏ trên nút tab Khác; mục "Thông báo" ở thanh trái trang quản lý (giữa Bảng giá và Nhân viên).

## T045, T052: US4 (tra cứu gói và mẫu), US5 (thông tin công ty) - trang quản lý bản release và máy ảo (2026-11-14)

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| Tab Khác | Khối mới trên Hồ sơ: Thông báo, Gói và mẫu, Công ty | `screens/app-more-three-items.png` |
| Gói và mẫu | "Gói (7)", "Mẫu bày trí (9)"; mỗi gói ghi "N món chuẩn" và giá | `screens/app-catalog-packages.png` |
| Tìm "xe" (gõ không dấu) ở tab Mẫu bày trí | Chỉ còn "Cúng xe mới · 3 ảnh · 5 bước" kèm ảnh nhỏ đầu tiên | `screens/app-catalog-search-xe.png` |
| Chi tiết DH000147, dòng "Gói · Gói 1 · 999.000đ · Hàng chuẩn ›" | Mở màn gói với hàng chuẩn đã chụp trong đơn, dòng "Hàng chuẩn lúc tạo đơn" (Trái cây, Hoa cúng, Nhang đèn) | `screens/app-package-from-order.png` |
| Cài đặt trên trang quản lý: nhập "12345", Lưu | Báo "Số điện thoại cần 10 chữ số, bắt đầu bằng 0" ngay dưới ô, không lưu | `screens/web-settings-phone-error.png` |
| Nhập "0900.000-100", Lưu | Máy chủ lưu "0900000100" | — |
| App, Công ty | Tên, địa chỉ, "0900 000 100" | `screens/app-company.png` |
| Bấm Gọi | Mở trình gọi điện với số 0900000100 (chưa gọi) | — |
| Bấm Chỉ đường | Mở Google Maps với `maps/search/?api=1&query=<địa chỉ công ty>` | — |

Lỗi tìm thấy khi làm và đã sửa:
- Màn Công ty ở màn 320 điểm, chữ 1,5 lần thì nút "Chỉ đường" tràn 20 điểm (test bắt được). Màn hẹp giờ đặt nút xuống dưới dòng.
- Ảnh nhỏ của mẫu ném lỗi khi dữ liệu ảnh hỏng. Đã thêm ô thay thế.
- `ApiException` ở core chưa đọc `field` của lỗi máy chủ. Đã thêm (có test) để lỗi số điện thoại hiện dưới đúng ô.

Giao diện thay đổi so với trước: trong chi tiết đơn, dòng "Gói" chỉ có chữ được thay bằng dòng lối vào "Gói · <tên> · <giá> · Hàng chuẩn ›". Gói đã ngưng của đơn cũ (không có bản chụp) vẫn hiện dòng nhưng không có mũi tên, không bấm được.

## T053–T055: Tổng kết Phase 9 (2026-11-14)

### Rà toàn bộ (T053)

- Test với `TZ=UTC`: backend 551/551 (64 bộ), app nhân viên 338, trang quản lý 180, core 145. `flutter analyze` hai app không lỗi.
- Không còn tham chiếu `template_items` hay hàng hóa của mẫu, trừ test kiểm bảng đó đã bị xóa (`info-schema.e2e-spec.ts`).
- Dữ liệu trong seed, test, ảnh chụp đều giả: số dạng `09000xxxxx`, "Công ty Mẫu", "1 Đường Mẫu", ảnh mẫu là khối màu tạo bằng ffmpeg. Số tài khoản thử `0399690088` (đã có từ các phase trước) còn trong bản mẫu đã duyệt.

### Tiêu chí thành công

| Tiêu chí | Kết quả | Bằng chứng |
|---|---|---|
| SC-001 nhãn thêm, bớt, đổi | Đạt: đơn có cả ba loại (DH000147), đơn đúng chuẩn ("Đúng chuẩn …", test), đơn trước phase (DH000140, `itemDiff = null`, không nhãn) | T021, `order-standard-items.e2e-spec.ts`, `courier_order_test.dart` |
| SC-002 mở mẫu 1 chạm, ảnh đầu ≤ 2 giây | Đạt: khoảng 0,44 giây, lần tải đầu từ máy chủ | T030 (đọc `pts_time` từ video quay màn hình) |
| SC-003 mất mạng vẫn mở được mẫu và thông báo đã xem | Đạt: khởi động lạnh khi tắt wifi và dữ liệu, mẫu đủ ảnh và bước, thông báo đọc được | T030, T040 |
| SC-004 thông báo tới máy ≤ 1 phút | Đạt: dưới 1 giây (15:25:42.100 → 15:25:42.994 UTC) | T040 |
| SC-005 số chưa đọc khớp | Đạt: đọc trên máy khác (e2e), đọc khi mất mạng rồi đồng bộ, thông báo bị gỡ biến mất | `announcements.e2e-spec.ts`, `announcements_controller_test.dart`, T040 |
| SC-006 không tràn | Đạt: test 320 điểm chữ 1,5 lần cho mọi màn mới của app; test 1280×800 (cả chữ 1,5 lần) cho hộp sửa mẫu và trang Thông báo; ảnh chụp trang quản lý ở 1280×800 | các `*_test.dart`, `screens/web-*.png` |

### Đối chiếu bản mẫu đã duyệt (`mock/tra-cuu.html`)

Giữ đúng: nhãn thêm/bớt/đổi và món bớt gạch ngang ở chi tiết đơn; dòng lối vào Gói và Mẫu bày trí; màn mẫu (ảnh lướt "1/3", ảnh nhỏ, bước đánh số tròn, ghi chú cuối); tab Khác có ba mục mới trên Hồ sơ; danh sách thông báo (chấm chưa đọc, "· đã sửa", hai dòng nội dung); Gói và mẫu (hai tab con, ô tìm không dấu); Công ty (Chỉ đường, Gọi); trang quản lý: hàng chuẩn của gói, ảnh và cách bày của mẫu, mục Thông báo, ô số điện thoại ở Cài đặt.

Khác bản mẫu có chủ đích:
- Giới hạn ảnh mẫu ghi "tối đa 3 MB/ảnh" (bản mẫu ghi 10 MB; plan đã chốt 3 MB).
- Trang quản lý: Thông báo là một trang riêng ở thanh trái (giữa Bảng giá và Nhân viên), danh sách đã đăng nằm dưới form đăng như bản mẫu.
- Thêm (không có trong bản mẫu): bấm "Thêm bước" thì con trỏ vào ô mới, Enter ở bước cuối thêm bước kế tiếp.

### Giao diện bị bỏ hoặc đổi

- **Bỏ**: bảng hàng hóa trong hộp sửa mẫu bày trí, thay bằng dòng báo "Danh sách hàng hóa của mẫu đã chuyển sang hàng chuẩn của gói" cùng khung Ảnh mẫu và Cách bày.
- **Đổi**: chọn mẫu khi tạo đơn không còn điền hàng hóa; hàng hóa lấy từ gói.
- **Đổi**: chi tiết đơn trên app, hai dòng "Gói", "Mẫu" chỉ có chữ thành dòng lối vào bấm được. Đơn không có id gói/mẫu vẫn hiện dòng chữ như trước.
