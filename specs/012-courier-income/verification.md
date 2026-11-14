# Verification: Tab Thu nhập và tab Giao hàng (Phase 012)

## T001 - Trước khi sửa code (2026-11-13)

Nhánh `012-courier-income` tách từ `main` tại `1aab534` (đã merge Phase 6, PR #9). `make check` 6 phần đạt (secrets, pub, mobile, admin, core, backend) trước khi viết code Phase 012.

## MVP: US1 (Thu nhập · Ngày) và US3 (Giao hàng hai mục) - máy ảo (2026-11-13)

Máy ảo Pixel_6 khởi động lạnh, bản release trỏ `10.0.2.2`, tài khoản thử giả `0900000021`. Dữ liệu: 3 đơn hôm nay DH000135–137 (giá 1.000.000đ, cọc 0) đặt thẳng sang Đã tới trong DB dev.

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| Thanh đáy | Ba tab Giao Hàng, Thu nhập, Khác; mở app ở Giao Hàng | `screens/deliver-sections.png` |
| Tab Giao hàng | Tab trên "Giao hàng (3)"; mục "Đang giao · 3" mở | `screens/deliver-sections.png` |
| Hoàn thành DH000135 | Thẻ sang mục Đã giao ngay: "Đang giao · 2", "Đã giao · 1 · công 120.000đ" | — |
| Tab Thu nhập khi còn 2 đơn | "Công hôm nay · chờ chốt ca 120.000đ"; Ca đang mở 1.000.000 / 120.000 / 880.000đ; Chốt ca tắt "Còn 2 đơn đang giao…"; đơn có "Đơn đầu 120.000đ" | `screens/income-day-open.png` |
| Giao hết | "Đang giao · 0", ô "Đã giao hết đơn hôm nay" + "Chốt ca ở tab Thu nhập" (bấm chuyển sang tab Thu nhập), "Đã giao · 3 · công 320.000đ" thu gọn; không có nút Chốt ca | `screens/deliver-all-done.png` |
| Chốt ca | Ca đang mở 3.000.000 / 320.000 / 2.680.000đ, nút bật; hỏi lại "Chốt ca với 3 đơn?"; máy chủ có ca 15:56 · 3 đơn · 3.000.000 / 320.000 / 2.680.000đ; app: ca mở về 0, hết "chờ chốt ca", "Chốt lúc 15:56 · 3 đơn · Công 320.000đ · Chờ đối soát" | `screens/income-day-ready.png`, `screens/income-day-closed.png` |
| Lùi về 12/11 | "Công ngày 12/11", 2 đơn 220.000đ, ca 11:16 Chờ đối soát, không có Ca đang mở | — |

Lỗi tìm thấy trên máy ảo và đã sửa: thanh chia "Công giữ lại / Nộp công ty" không hiện (các ô màu cao 0). Thêm kiểm tra chiều cao trong `open_shift_card_test.dart` (thấy đỏ), sửa `crossAxisAlignment: stretch`; đồng thời bỏ đoạn xám thừa (tổng thanh = công + phần nộp).

Chưa chạy trên máy ảo: mất mạng ở tab Thu nhập và mở lại app để kiểm mặc định mở/đóng hai mục (đã có test widget); làm ở T033.

## T027: US2 (Thu nhập · Tháng) - máy ảo (2026-11-13)

Cùng máy ảo, bản release trỏ `10.0.2.2`, tài khoản `0900000021`. Thêm đơn giả DH000138 ("Khách Thử Tháng", ngày lễ 13/11, giá 1.000.000đ) qua API quản lý, giao cho tài khoản thử, rồi trên app: Đã liên hệ → Xuất phát → Tới nơi (ảnh) → ba ảnh báo cáo → Tiền mặt → Hoàn thành.

| Kiểm tra (quickstart mục 3) | Kết quả | Ảnh |
|---|---|---|
| Trước khi chốt ca | "Tổng tháng 11 · 1.060.000đ", Ngày làm 3, Đơn hàng 10, Phí đơn 1.060.000đ, Phí km 0đ; ô "Chờ chốt ca: 1 đơn · công tạm 100.000đ"; tổng chưa gồm DH000138. Ngày 13 vẫn tròn xanh vì đã có ca 15:56 (quy tắc: ngày có đơn trong ca đã chốt là CLOSED) | `screens/income-month-pending.png` |
| Sau khi chốt ca (tab Ngày, "Chốt ca (1 đơn)") | 1.160.000đ, Đơn hàng 11 (tăng đúng 1 đơn · 100.000đ), hết ô chờ chốt ca; danh sách "Ca đã chốt · 4 ca", mới nhất trước: 13/11 16:17 · 1 đơn, 13/11 15:56 · 3 đơn, 12/11 11:16 · 2 đơn (Chờ đối soát), 11/11 23:02 · 5 đơn (Đã đối soát) | `screens/income-month-closed.png` |
| Bấm ca 11/11 | Sang tab Ngày: "Công ngày 11/11 · 520.000đ · 5 đơn hoàn thành" | — |
| Bấm ngày 12 trên lịch | Sang tab Ngày: "Công ngày 12/11 · 220.000đ · 2 đơn" | — |
| Chọn T10 | "Tổng tháng 10 · 0đ", lịch tháng 10 không tô ngày nào, "Chưa chốt ca nào trong tháng" | `screens/income-month-empty.png` |
| Chọn năm 2025 | Tải 12/2025, hàng chip T7–T12 của năm 2025 | — |
| Màn 320 điểm, chữ 1,5 lần | Test widget `month_view_test.dart` không tràn | — |

Lỗi tìm thấy và đã sửa (mỗi lỗi có test đỏ trước):

- Hàng chọn tháng cắt mất chip tháng hiện tại ở mép phải (chip T11 tới 427,5 điểm trên màn 390). Đổi sang bám phải, tháng mới nhất bên phải.
- Chọn năm trước thì hàng chip vẫn là 6 tháng của năm nay, không có tháng nào khớp tháng đang xem. Hàng chip giờ là 6 tháng tính tới tháng hiện tại, hoặc 6 tháng cuối của năm đang chọn.
- Màn 320 điểm, chữ 1,5 lần: dòng ca đã chốt bị ép chữ thành cột hẹp (tràn 5 điểm). Khi hàng hẹp hơn 240 điểm, nhãn đối soát xuống dưới dòng "Công …"; màn thường giữ nhãn bên phải như bản mẫu.

## T028–T030: US4 (bỏ màn Ca làm cũ) - máy ảo (2026-11-13)

- Đối chiếu `shift_screen_test.dart` trước khi xóa: ba số và "Công ty trả bạn", nút Chốt ca tắt kèm lý do, máy chủ báo còn đơn đang giao, chốt ca hỏi lại và báo kết quả, màn 320 điểm đều có ở `open_shift_card_test.dart`; danh sách đơn kèm công và ca đã chốt kèm nhãn đối soát có ở `day_view_test.dart`. Không phải chuyển trường hợp nào.
- Test mới trong `home_shell_test.dart`: có ca làm thì tab Khác vẫn không có mục Ca làm (đỏ trước khi xóa, xanh sau). Hai chỗ `shift-open` trong `today_view_test.dart` (key không còn tồn tại nên luôn đúng) đổi sang tìm nút có chữ "Chốt ca" / "Chốt ca (n đơn)".
- Đã xóa `shift_screen.dart`, `shift_screen_test.dart`, mục Ca làm ở `more_page.dart`, `_openShift`/`onOpenShift` ở `home_shell.dart`. `grep -rn "ShiftScreen\|more-shift\|shift-open\|onOpenShift" apps/mobile` chỉ còn một chỗ: dòng kiểm `more-shift` không có trong `home_shell_test.dart`.
- Máy ảo: tab Khác chỉ còn Hồ sơ, Đổi mật khẩu, Kiểm tra kết nối, Đăng xuất (`screens/more-no-shift.png`).

## T033: Tổng kết (2026-11-13)

### Giao diện bị bỏ hoặc đổi so với trước Phase 012

- **Bỏ nút Chốt ca ở đầu tab Giao hàng** (trước là tab Đang giao). Giao hết đơn thì ô "Đã giao hết đơn hôm nay" có nút "Chốt ca ở tab Thu nhập" dẫn sang tab Thu nhập.
- **Bỏ mục Ca làm ở tab Khác** và **màn Ca làm riêng**. Mọi thứ của màn đó (ba số tiền, nút Chốt ca, ca đã chốt) giờ ở tab Thu nhập > Ngày.
- **Đổi tên tab trên "Đang giao" thành "Giao hàng"**, chia hai mục Đang giao / Đã giao. Đơn đã giao không còn nằm lẫn trong danh sách mà gom vào mục Đã giao, thu gọn sẵn.
- **Tab giữa của thanh đáy hiện lại**, tên là "Thu nhập" (ẩn từ Phase 009).
- **Tab Tháng không có thống kê tiền mặt hay chuyển khoản** (theo yêu cầu chủ dự án, khác đề bài ban đầu).

### Đối chiếu bản mẫu `mock/thu-nhap.html`

Khớp bố cục: đầu màn gradient, hai tab con, khối Ca đang mở (ba số, thanh chia, nút Chốt ca), danh sách đơn kèm công, tab Tháng có hàng chip, ô chờ chốt ca, thẻ số liệu, lịch và danh sách ca. Khác bản mẫu: hàng chip tháng bám phải (tháng mới nhất bên phải) để tháng hiện tại luôn hiện; dòng ca đã chốt ở màn rất hẹp cho nhãn đối soát xuống dòng.

### Mất mạng và mở lại app (máy ảo)

- Tắt wifi và dữ liệu: tab Ngày hiện "Chưa có mạng · số liệu lúc 16:21" và các số đã tải; nút Chốt ca tắt kèm "Chưa có mạng, cần có mạng để chốt ca". Tab Tháng hiện số tháng đã lưu kèm giờ (`screens/income-day-offline.png`).
- Mở lại app (force-stop rồi mở): mục Đang giao mở, mục Đã giao thu gọn ("Đã giao · 4 · công 420.000đ", không hiện thẻ).

### Tiêu chí thành công

| Tiêu chí | Kết quả | Bằng chứng |
|---|---|---|
| SC-001 | Đạt: một lần chạm tab Thu nhập là thấy nút Chốt ca | Máy ảo; `home_shell_test.dart` |
| SC-002 | Đạt: số ngày và tháng khớp tính tay; đơn chưa chốt không cộng vào tháng, chốt xong cộng đúng 100.000đ; tiền mặt nhỏ hơn công ghi "Công ty trả bạn" | `income.e2e-spec.ts`, `open_shift_card_test.dart`, máy ảo mục T027 |
| SC-003 | Đạt theo thiết kế: mục Đang giao nằm trên, mở sẵn; đơn đã giao gom vào mục Đã giao thu gọn. Chưa thử với đúng 20 đơn trên máy ảo | `today_view_test.dart` |
| SC-004 | Đạt: hoàn thành đơn thì thẻ sang mục Đã giao ngay, kể cả khi đơn chưa gửi được (test widget); chốt ca xong tổng tháng tăng ngay. Chưa đo thời gian 1 giây bằng số và chưa thử hoàn thành đơn khi mất mạng trên máy ảo | `today_view_test.dart`, máy ảo |
| SC-005 | Đạt: màn 320 điểm chữ 1,5 lần không tràn ở tab Thu nhập (Ngày, Tháng, thẻ ca) và tab Giao hàng | test widget từng màn |

### Cổng chất lượng

- `make check` (2026-11-13): 6 phần đạt (secrets, pub, mobile, admin, core, backend; backend 58 bộ, 476 test).
- Test thu nhập chạy với `TZ=UTC`: app 27 test, backend `income`, `permission-matrix`, `shifts` 195 test đạt.
- `grep -rni "tip" apps/mobile/lib`: chỉ có `tooltip`.

### Hai điểm ghi nhận sau T033, đã sửa (2026-11-14, chủ dự án duyệt sửa trước khi push)

- Mất mạng: dòng "Chưa có mạng · số liệu lúc …" từng hiện hai lần ở tab Ngày (đầu trang và trong khối Ca đang mở). Giờ trang đã báo thì thẻ ca không lặp lại (`OpenShiftCard.showOffline`); lý do tắt nút Chốt ca vẫn hiện. Test: `day_view_test.dart` "mất mạng có ca đang mở".
- Nhãn khung Đơn hoàn thành từng ghi "chờ chốt ca" cho cả ngày khi chỉ một phần đơn chưa chốt. Giờ ghi số đơn chưa chốt ("4 đơn · 451.000đ · 2 chờ chốt ca", đơn chưa gửi cũng được đếm); cả ngày chưa chốt thì vẫn "chờ chốt ca" như bản mẫu. Test: `day_view_test.dart` "chỉ đếm riêng đơn chưa chốt ca".
