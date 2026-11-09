# Feature Specification: Chạy chuyến giao thật

**Feature Branch**: `008-delivery-run`

**Created**: 2026-11-09

**Status**: Draft

**Input**: Phase 5. Chạy chuyến giao thật trên tuyến của Phase 4. Ở mục Đơn lên tuyến, nhân viên bấm Xuất phát ở đơn kế tiếp, đi theo Chỉ đường, tới nơi bấm Tới nơi và chụp ảnh có vị trí. Số km mỗi chặng tính bằng GPS thực tế, chỉ theo dõi vị trí khi đang chạy đơn; nhân viên được sửa số km, hệ thống giữ cả số GPS gốc và số đã sửa. Cảnh báo trễ khi còn 30 phút (quản lý chỉnh ở Cài đặt) tới giờ hẹn mà chưa Xuất phát hoặc chưa Tới nơi: app nhắc nhân viên, trang quản lý đánh dấu đơn trễ. Quản lý xem đơn đang chạy, đã tới, km từng chặng, ảnh tới nơi, đơn trễ. Ảnh báo cáo hoàn thành, thu tiền, tính tiền để Phase 6.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Nhân viên chạy từng đơn trên tuyến (Priority: P1)

Sáng hôm giao, nhân viên mở mục Đơn lên tuyến, bấm Xuất phát ở đơn kế tiếp; app bắt đầu ghi quãng đường và mở Chỉ đường. Tới nhà khách, nhân viên bấm Tới nơi, chụp một ảnh tại chỗ; app dừng ghi quãng đường, hiện số km của chặng để xác nhận, rồi gợi ý đơn kế tiếp.

**Why this priority**: Đây là luồng giao thật mỗi ngày; có nó thì quản lý biết đơn nào đang chạy, đơn nào đã tới.

**Independent Test**: Tuyến có hai đơn. Bấm Xuất phát ở đơn 1, đi một quãng, bấm Tới nơi, chụp ảnh, xác nhận km; đơn 1 hiện "Đã tới" kèm km và ảnh, đơn 2 được gợi ý Xuất phát.

**Acceptance Scenarios**:

1. **Given** tuyến có đơn chưa chạy, **When** mở mục Đơn lên tuyến, **Then** đơn đầu tiên chưa tới có nút Xuất phát nổi bật; các đơn khác vẫn Xuất phát được.
2. **Given** chưa có đơn nào đang chạy, **When** bấm Xuất phát ở một đơn, **Then** đơn chuyển "Đang tới", app bắt đầu ghi quãng đường, hiện thông báo thường trực "Đang chạy đơn <mã> · đang ghi quãng đường" và hỏi có mở Chỉ đường không.
3. **Given** đang có một đơn "Đang tới", **When** bấm Xuất phát ở đơn khác, **Then** app không cho và nhắc phải Tới nơi hoặc Hủy xuất phát đơn đang chạy trước.
4. **Given** đơn "Đang tới", **When** bấm Tới nơi, **Then** app mở máy ảnh; chụp xong thì dừng ghi quãng đường, hiện số km GPS của chặng (một chữ số thập phân) để nhân viên xác nhận hoặc sửa; lưu xong đơn chuyển "Đã tới" kèm giờ tới, km và ảnh.
5. **Given** bấm Xuất phát nhầm, **When** bấm Hủy xuất phát, **Then** đơn về lại trạng thái trước, quãng đường đã ghi bị bỏ, lịch sử đơn ghi lại lần hủy.
6. **Given** đơn đã tới, **When** xem tuyến, **Then** đơn có nhãn "Đã tới HH:mm · N km" và vẫn mở được ảnh; đơn kế tiếp chưa tới được gợi ý Xuất phát.
7. **Given** đang mất mạng, **When** bấm Xuất phát, Tới nơi, chụp ảnh, **Then** mọi thao tác lưu trên máy, hiện "Chưa đồng bộ", tự gửi lên khi có mạng, không tạo trùng.

---

### User Story 2 - Ghi km bằng GPS và sửa khi cần (Priority: P1)

Số km mỗi chặng là quãng đường thực tế máy đi được từ lúc Xuất phát tới lúc Tới nơi. Khi GPS lỗi hoặc quên bấm, nhân viên sửa được số km; quản lý thấy cả số GPS gốc và số đã sửa.

**Why this priority**: Km là cơ sở tính phụ phí km ở Phase 6; cần có số liệu thật ngay từ chuyến đầu.

**Independent Test**: Chạy một chặng thật khoảng 2 km: số km GPS nằm trong khoảng 1,7–2,3 km. Sửa thành 2,5 km: trang quản lý hiện "2,5 km (GPS 2,0 km)".

**Acceptance Scenarios**:

1. **Given** đơn "Đang tới", **When** máy di chuyển, **Then** app cộng dồn quãng đường, bỏ qua các điểm sai lệch lớn (nhảy vị trí, độ chính xác kém) để không cộng thừa.
2. **Given** bước xác nhận km khi Tới nơi, **When** nhân viên sửa số km, **Then** lưu số đã sửa cùng số GPS gốc; trang quản lý hiện cả hai.
3. **Given** đơn đã tới trong ngày, **When** nhân viên mở đơn và sửa km, **Then** sửa được tới hết ngày hôm đó; sau đó chỉ quản lý sửa được.
4. **Given** nhân viên từ chối quyền vị trí, **When** bấm Xuất phát, **Then** app vẫn cho chạy đơn, ghi "Không có GPS" và bắt nhập km khi Tới nơi.
5. **Given** app bị tắt hoặc máy khởi động lại giữa chặng, **When** mở lại app, **Then** đơn vẫn "Đang tới", quãng đường đã ghi không mất và tiếp tục ghi.

---

### User Story 3 - Cảnh báo trễ (Priority: P2)

Mỗi đơn có giờ hẹn. Khi còn 30 phút (quản lý chỉnh được) tới giờ hẹn mà nhân viên chưa Tới nơi, app nhắc nhân viên và trang quản lý đánh dấu "Sắp trễ"; qua giờ hẹn mà chưa tới thì thành "Trễ".

**Why this priority**: Giúp xử lý sớm (gọi khách báo, chuyển người khác) trước khi lỡ giờ cúng.

**Independent Test**: Ngưỡng 30 phút, đơn hẹn 10:00 chưa Xuất phát: lúc 9:30 máy nhân viên nhận nhắc "Còn 30 phút tới giờ hẹn đơn <mã>, chưa xuất phát"; trang quản lý hiện "Sắp trễ"; 10:00 chưa tới thì hiện "Trễ".

**Acceptance Scenarios**:

1. **Given** đơn có giờ hẹn và chưa Tới nơi, **When** tới mốc (giờ hẹn trừ ngưỡng), **Then** máy nhân viên hiện nhắc kể cả khi app đang tắt hoặc mất mạng; nội dung ghi rõ chưa Xuất phát hay đang trên đường.
2. **Given** đơn đã Tới nơi trước mốc, **When** tới mốc, **Then** không nhắc.
3. **Given** trang quản lý, **When** đơn qua mốc mà chưa tới, **Then** đơn có nhãn "Sắp trễ"; qua giờ hẹn mà chưa tới thì "Trễ"; tới nơi sau giờ hẹn thì ghi "Tới trễ N phút".
4. **Given** đơn không có giờ hẹn, **When** xét cảnh báo, **Then** không nhắc, không đánh dấu.
5. **Given** quản lý đổi ngưỡng ở mục Cài đặt (10–120 phút), **When** app tải lại đơn, **Then** mốc nhắc tính theo ngưỡng mới.
6. **Given** quản lý đổi giờ hẹn hoặc chia đơn cho người khác, **When** app nhận thay đổi, **Then** nhắc cũ bị bỏ, nhắc mới đặt theo giờ mới cho đúng người.

---

### User Story 4 - Quản lý theo dõi chuyến giao (Priority: P2)

Trên trang quản lý, quản lý xem trong ngày: đơn nào đang chạy, đã tới, trễ; mỗi đơn đã tới có giờ tới, km (GPS và đã sửa) và ảnh tới nơi kèm vị trí chụp.

**Why this priority**: Quản lý cần nắm tiến độ để xử lý sự cố và có số km đúng cho Phase 6.

**Independent Test**: Nhân viên chạy xong một đơn; trên trang quản lý, tuyến của nhân viên ngày đó hiện đơn "Đã tới 09:12 · 3,4 km", bấm vào xem ảnh và mở vị trí chụp trên bản đồ.

**Acceptance Scenarios**:

1. **Given** mục Đơn hàng, **When** lọc theo trạng thái, **Then** có thêm Đang tới, Đã tới và bộ lọc Trễ.
2. **Given** tuyến của nhân viên trên trang quản lý, **When** mở, **Then** mỗi đơn hiện trạng thái chạy, giờ xuất phát, giờ tới, km, nhãn Sắp trễ hoặc Trễ.
3. **Given** đơn đã tới, **When** bấm xem ảnh, **Then** thấy ảnh, giờ chụp và nút mở vị trí chụp trên bản đồ.
4. **Given** km nhân viên đã sửa, **When** xem, **Then** hiện "N km (GPS M km)"; quản lý sửa được km kèm lý do, lịch sử đơn ghi lại.
5. **Given** tài khoản nhân viên, **When** xem ảnh, km của đơn người khác, **Then** bị từ chối.

---

### Edge Cases

- Quản lý hủy hoặc chia lại đơn đang "Đang tới": máy nhân viên dừng ghi quãng đường, báo đơn đã bị lấy lại, quãng đường đã ghi vẫn lưu trong lịch sử để đối chiếu.
- Nhân viên bấm Tới nơi khi chưa thực sự tới: không chặn (không có tọa độ khách), nhưng ảnh có vị trí chụp để quản lý đối chiếu.
- GPS mất tín hiệu một đoạn (hầm, nhà cao tầng): khi có lại tín hiệu, đoạn bị mất được tính theo đường thẳng giữa hai điểm tốt nếu tốc độ suy ra hợp lệ theo FR-006; nếu không thì bỏ đoạn đó. Chặng có đoạn mất tín hiệu quá 2 phút được đánh dấu "GPS gián đoạn" để nhân viên và quản lý xem lại km.
- Máy hết pin giữa chặng: khi mở lại vẫn "Đang tới", quãng đường thiếu đoạn hết pin, nhân viên sửa km nếu cần.
- Chụp ảnh thất bại hoặc từ chối quyền máy ảnh: không cho Tới nơi khi chưa có ảnh; app giải thích cần ảnh và cách cấp quyền.
- Đơn chưa đồng bộ khi quản lý xem: quản lý thấy trạng thái cuối cùng máy chủ nhận được; nhân viên thấy "Chưa đồng bộ".
- Nhân viên đăng xuất khi đang chạy đơn: app hỏi lại, nếu đồng ý thì dừng ghi quãng đường, đơn giữ "Đang tới" và cảnh báo vẫn tính ở phía quản lý.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Đơn trên tuyến có thêm hai trạng thái theo thứ tự: Đã liên hệ → Đang tới (khi Xuất phát) → Đã tới (khi Tới nơi). Hủy xuất phát đưa Đang tới về Đã liên hệ.
- **FR-002**: Mỗi nhân viên chỉ có tối đa một đơn Đang tới cùng lúc. Xuất phát được ở bất kỳ đơn Đã liên hệ nào của mình; app gợi ý đơn đầu tiên chưa tới theo thứ tự tuyến.
- **FR-003**: Xuất phát ghi thời điểm xuất phát và bắt đầu ghi vị trí; app hỏi mở Chỉ đường với điểm đi theo Phase 4.
- **FR-004**: Tới nơi bắt buộc chụp đúng một ảnh bằng máy ảnh trong app (ảnh báo cáo nhiều tấm thuộc Phase 6) (không chọn ảnh có sẵn); ảnh kèm thời điểm và vị trí chụp. Sau ảnh, nhân viên xác nhận hoặc sửa số km rồi lưu; lưu ghi thời điểm tới.
- **FR-005**: Vị trí chỉ được ghi trong khoảng từ Xuất phát tới Tới nơi (hoặc Hủy xuất phát, hoặc đơn bị lấy lại). Lần đầu chạy đơn, app giải thích lý do và xin quyền; khi đang ghi luôn có thông báo thường trực trên máy.
- **FR-006**: Số km GPS của chặng là tổng quãng đường giữa các điểm vị trí hợp lệ, bỏ điểm có độ chính xác kém hơn 50 m và điểm nhảy với tốc độ suy ra vượt 120 km/h; làm tròn 0,1 km.
- **FR-007**: Hệ thống lưu số km GPS gốc và số km đã sửa (nếu có) riêng biệt; số dùng về sau là số đã sửa nếu có, không thì số GPS. Nhân viên sửa được tới hết ngày giao; quản lý sửa được bất kỳ lúc nào kèm lý do. Mọi lần sửa ghi vào lịch sử đơn.
- **FR-008**: Không có quyền vị trí hoặc không ghi được điểm nào thì số km GPS để trống, chặng ghi "Không có GPS" và nhân viên phải nhập km khi Tới nơi.
- **FR-009**: Xuất phát, Hủy xuất phát, Tới nơi, ảnh, km và các điểm vị trí lưu trên máy khi mất mạng, tự đồng bộ khi có mạng, mỗi thao tác chỉ ghi một lần dù gửi lại; trạng thái "Chưa đồng bộ" luôn hiện trên đơn.
- **FR-010**: Mục Cài đặt có thêm "Cảnh báo trễ trước giờ hẹn" (10–120 phút, mặc định 30).
- **FR-011**: Đơn có giờ hẹn mà chưa Tới nơi: tới mốc (giờ hẹn trừ ngưỡng) thì máy nhân viên nhắc, kể cả khi app tắt hoặc mất mạng; nhắc được đặt lại khi giờ hẹn, ngưỡng hoặc người giữ đơn thay đổi, và bị bỏ khi đơn đã tới, bị lấy lại hoặc hủy.
- **FR-012**: Trang quản lý đánh dấu "Sắp trễ" từ mốc tới giờ hẹn và "Trễ" sau giờ hẹn đối với đơn chưa tới; đơn tới sau giờ hẹn ghi "Tới trễ N phút". Giờ hẹn tính theo giờ Việt Nam.
- **FR-013**: Mục Đơn hàng trên trang quản lý có lọc Đang tới, Đã tới và Trễ. Tuyến của nhân viên trên trang quản lý hiện giờ xuất phát, giờ tới, km (GPS và đã sửa), nhãn trễ; xem được ảnh tới nơi, giờ chụp và mở vị trí chụp trên bản đồ.
- **FR-014**: Quản lý hủy hoặc chia lại đơn Đang tới thì máy nhân viên dừng ghi vị trí và báo đơn đã bị lấy lại; phần quãng đường đã ghi được lưu trong lịch sử đơn.
- **FR-015**: Nhân viên chỉ thao tác và xem ảnh, km, vị trí của đơn mình đang giữ; chỉ quản lý xem của mọi nhân viên.
- **FR-016**: Các điểm vị trí chi tiết được giữ 30 ngày rồi tự xóa, chỉ giữ lại số km của chặng; ảnh tới nơi giữ 12 tháng.
- **FR-017**: Giao diện mới theo bộ thiết kế đã duyệt của từng ứng dụng (thẻ đơn của mục Đơn lên tuyến, khuôn men lam của trang quản lý); vùng bấm tối thiểu 44 điểm, không tràn ở màn 320 điểm và chữ 1,5 lần.

### Key Entities

- **Lượt chạy đơn**: thuộc một đơn và một nhân viên; thời điểm xuất phát, thời điểm tới (nếu đã tới), bị hủy hay không, km GPS, km đã sửa, ai sửa và lý do, trạng thái GPS (bình thường, gián đoạn, không có).
- **Điểm vị trí**: thuộc một lượt chạy; vĩ độ, kinh độ, độ chính xác, thời điểm; giữ 30 ngày.
- **Ảnh tới nơi**: thuộc một lượt chạy; ảnh, thời điểm chụp, vị trí chụp; giữ 12 tháng.
- **Cài đặt công ty**: thêm ngưỡng cảnh báo trễ.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Nhân viên Xuất phát một đơn trong 1 thao tác và Tới nơi (chụp ảnh, xác nhận km) trong dưới 30 giây.
- **SC-002**: Trên chặng thật 2–10 km đường phố, số km GPS lệch không quá 10% so với quãng đường trên bản đồ của đúng đường đã đi.
- **SC-003**: 100% đơn có giờ hẹn mà chưa tới đều được nhắc trên máy đúng mốc (sai lệch không quá 1 phút), kể cả khi app tắt hoặc mất mạng.
- **SC-004**: Thao tác làm khi mất mạng lên máy chủ đầy đủ, không trùng, trong vòng 1 phút sau khi có mạng lại.
- **SC-005**: Ngoài lúc có đơn Đang tới, app không ghi bất kỳ điểm vị trí nào (kiểm bằng nhật ký vị trí trên máy chủ).
- **SC-006**: Quản lý thấy trạng thái Đang tới, Đã tới của nhân viên chậm không quá 1 phút khi có mạng.
- **SC-007**: Một ngày chạy thử với 5 đơn thật: mọi đơn đi đủ Xuất phát → Tới nơi, có km và ảnh trên trang quản lý.

## Assumptions

- Chủ dự án chốt ngày 2026-11-09: km tính bằng GPS thực tế lúc chạy đơn; nhân viên được sửa, hệ thống giữ số gốc; cảnh báo trễ mặc định 30 phút, chỉnh ở Cài đặt.
- Giờ hẹn là giờ "Có mặt" của đơn (giờ cúng) theo giờ Việt Nam.
- Không có tọa độ nhà khách (không dùng dịch vụ đổi địa chỉ ra tọa độ trả phí), nên không tự kiểm "đã tới đúng nhà"; ảnh có vị trí chụp là bằng chứng để quản lý đối chiếu.
- Quản lý không xem vị trí trực tiếp của nhân viên trên bản đồ ở phase này; chỉ thấy trạng thái, km và vị trí chụp ảnh. Xem vị trí trực tiếp nếu cần sẽ làm ở phase sau.
- Thời hạn lưu giữ (đề xuất, chờ chủ dự án duyệt): điểm vị trí chi tiết 30 ngày, ảnh tới nơi 12 tháng.
- Ảnh báo cáo hoàn thành, thu tiền mặt, VietQR, trạng thái Hoàn thành và tính tiền (gồm phụ phí km) thuộc Phase 6.
- Phase này kiểm trên máy ảo Android (giả lập đường đi) và ít nhất một máy Android thật. iOS dùng chung code nhưng chưa kiểm trên máy thật ở phase này.
- Mọi dữ liệu dùng trong phát triển và test là dữ liệu giả.
