# Verification: Tối ưu cảm giác dùng app nhân viên

## US5 - Bản cài thật (2026-11-11)

| Kiểm tra | Kết quả |
|---|---|
| `make apk HOST=10.0.2.2` | Build được, `~/Downloads/so-giao-hang.apk` 52 MB (bản gỡ lỗi 148 MB), dưới 74 MB (SC-004) |
| Cài đè lên bản gỡ lỗi trên máy ảo Pixel_6 (`adb install -r`) | Thành công, không phải gỡ; giữ phiên đăng nhập |
| Tải đơn qua `http://10.0.2.2:3000` | Màn Giao Hàng có đủ 5 đơn hôm nay, không có dòng "Đang xem dữ liệu lúc …" (dữ liệu tải mới) |
| Ghi nợ chặn `http` trước phát hành | `docs/master-plan.md` mục 7 Rủi ro |

## US1 - Đăng nhập liền mạch (2026-11-11, máy ảo Pixel_6, bản thật, tài khoản thử giả 0900000020 có 20 đơn hôm nay + 20 đơn ngày mai)

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| Bấm Đăng nhập | Khung nhập đóng ngay, chỗ nút Đăng nhập thành vòng tải "Đang vào…" | `screens/login-loading.png` |
| Tải xong | Xe chạy đi, giấy xé lộ màn chính đã có đủ 20 thẻ, số trên đầu 20 · 0 · 2; không thấy màn trống | `screens/login-tear-with-orders.png`, `screens/login-home-ready.png` |
| Sai mật khẩu | Khung trượt lên lại, giữ số điện thoại, ô mật khẩu trống, báo "Số điện thoại hoặc mật khẩu không đúng" | `screens/login-wrong-password.png` |
| Trang quản lý | Dùng trang đăng nhập riêng, không truyền `prepare`/`onBusyChanged`; `flutter analyze` sạch, test core giữ nguyên hành vi cũ | — |
| Mất mạng quá 8 giây, giảm chuyển động | Kiểm bằng test widget (`session_gate_test`, `intro_overlay_test`); thử tay ở bước kiểm chứng cuối (T044) | — |

Test: core 128 → thêm 12 (đạt hết), app thêm 4 (đạt hết); test cũ "mất mạng có thời điểm bản sao" sửa cách dựng (mở lại app bằng controller mới) vì màn không còn tải lại ngay sau khi vừa tải.

## US3 - Kéo thẻ (2026-11-11, máy ảo, bản thật, tài khoản thử giả 0900000021)

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| Giữ lâu thẻ chưa giao rồi kéo ở tab Đang giao | Thẻ nổi lên (to hơn 3%, bóng đổ), giữ màu trạng thái; thả thì hạ xuống, thứ tự lưu như feature 009. Kéo sát mép dưới thì danh sách tự cuộn (hành vi sẵn có của danh sách kéo) | `screens/drag-lifted-card.png` |
| Rung khi bắt đầu kéo | Test widget: đúng một lần `HapticFeedbackType.lightImpact` ở tab Đang giao và Xem tuyến; thẻ đã giao không rung. Máy ảo không rung được, cảm nhận rung kiểm trên máy thật (T044) | — |
| Giảm chuyển động | Test widget `lifted_card_test`: không phóng to, bóng hiện ngay | — |

## US4 - Tần số màn hình (2026-11-11)

| Kiểm tra | Kết quả |
|---|---|
| Build bản thật với `MainActivity` mới | Đạt |
| Máy ảo Pixel_6 (chỉ có chế độ 60 Hz) | App mở, đăng nhập, vuốt, kéo bình thường; không lỗi (`supportedModes` chỉ có một chế độ nên giữ nguyên) |
| Máy thật 90/120 Hz | Chờ chủ dự án nối điện thoại (T042) |

## US2 - Đo vuốt trước khi sửa (2026-11-11)

Máy ảo Pixel_6 (`-gpu host`), bản đo (`make perf`), tài khoản thử giả 0900000021: 20 đơn hôm nay (5 thẻ chớp), 20 đơn chờ liên hệ; vuốt 10 giây mỗi tab. **Số liệu máy ảo chỉ để so trước/sau, không dùng để kết luận độ mượt** (phần vẽ phụ thuộc card đồ họa giả lập); số đo máy thật bổ sung khi chủ dự án nối điện thoại.

| Tab | Khung | Trễ dựng / vẽ | Dựng TB / 90% / 99% / tệ nhất (ms) | Vẽ TB / 90% / 99% / tệ nhất (ms) |
|---|---|---|---|---|
| Đang giao | 392 | 28 / 116 | 6,7 / 14,6 / 22,5 / 95,5 | 12,4 / 22,9 / 30,7 / 48,2 |
| Chờ liên hệ | 563 | 7 / 275 | 2,0 / 2,5 / 16,1 / 24,1 | 16,2 / 24,1 / 30,3 / 38,3 |

Nhận xét: tab Đang giao tốn thời gian dựng gấp 3 lần tab Chờ liên hệ, khớp với chẩn đoán thẻ chớp dựng lại cả thẻ mỗi khung (research R3).

## US2 - Đo vuốt sau khi sửa (2026-11-11, cùng máy ảo, cùng kịch bản)

| Tab | Khung | Trễ dựng / vẽ | Dựng TB / 90% / 99% / tệ nhất (ms) | Vẽ TB / 90% / 99% / tệ nhất (ms) |
|---|---|---|---|---|
| Đang giao | 512 (trước 392) | 6 / 242 (trước 28 / 116) | 2,4 / 4,8 / 17,8 / 36,6 (trước 6,7 / 14,6 / 22,5 / 95,5) | 16,5 / 25,1 / 32,1 / 42,1 |
| Chờ liên hệ | 560 | 5 / 272 (trước 7 / 275) | 2,0 / 2,7 / 14,6 / 26,9 | 16,5 / 24,6 / 30,4 / 34,0 |

- Thời gian dựng tab Đang giao giảm khoảng 3 lần (TB 6,7 → 2,4 ms, 90% 14,6 → 4,8 ms), khung trễ do dựng 28 → 6: thẻ chớp không còn dựng lại nội dung.
- Thời gian vẽ trên máy ảo khoảng 16 ms ở cả hai tab, kể cả tab không có thẻ chớp: giới hạn card đồ họa giả lập. Số khung tab Đang giao tăng 392 → 512 vì mỗi khung dựng nhanh hơn nên máy ảo kịp vẽ nhiều khung hơn, kéo theo số khung vẽ trễ tăng. **Kết luận SC-002 cần số đo máy thật (T035).**
- Tab Chờ liên hệ: `ListView(children:)` cũ vốn đã chỉ gắn các thẻ đang thấy lên màn (test "chỉ dựng các thẻ gần màn hình" đạt ngay cả trước khi sửa); chuyển sang `ListView.builder` chỉ bớt việc tạo sẵn mô tả thẻ, số đo dựng gần như không đổi.
- Test widget mới: nội dung thẻ chớp dựng 1 lần trong 120 khung, nằm trong lớp vẽ riêng; đang giữ tay vuốt qua mốc 2 phút thì không tải, thả tay thì tải; thẻ mới có hiệu ứng, thẻ cũ không; vị trí cuộn giữ nguyên sau khi tải lại.

## Chốt phase (2026-11-11)

| Mục | Trạng thái |
|---|---|
| SC-005 - chủ dự án thử máy thật | Chủ dự án xác nhận vuốt trên điện thoại thật "ổn" với bản thật `make apk` (đăng nhập liền mạch, vuốt, kéo thẻ) |
| T035 - số đo `make perf` trên máy thật | Không đo theo quyết định chủ dự án; dùng xác nhận trên. Lệnh đo sẵn sàng (README) khi cần |
| T042 - tần số 90/120 Hz trên máy thật | Hoãn theo chủ dự án; code đã có, máy ảo 60 Hz chạy bình thường |
| T045 - bản cuối | Hoãn theo chủ dự án ("chưa cần build bản cuối"); `make apk HOST=<ip>` tạo bản bất kỳ lúc nào |
| Màn hoặc phần giao diện đổi so với bản đã duyệt | Không bỏ màn nào. Đổi: chỗ nút Đăng nhập thành vòng tải "Đang vào…" khi đang vào; thẻ đang kéo nổi lên có bóng; đơn mới hiện dần. Hoạt ảnh xe và xé giấy (Phase 3) giữ nguyên |
| Test backend chập chờn | Một lần `make check` đỏ phần backend rồi chạy lại đạt; không tái hiện được. Hai test đo giờ thật với ngưỡng 1 giây (chia 200 đơn, lọc 500 đơn) là nghi vấn khi máy ảo chạy cùng lúc: đổi sang lấy lần nhanh nhất trong 3 lần (`fastestMs`), vẫn giữ ngưỡng 1 giây |
