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
