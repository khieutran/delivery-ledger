# Feature Specification: Màn Giao Hàng mới của app nhân viên

**Feature Branch**: `009-courier-home`

**Created**: 2026-11-11

**Status**: Draft

**Input**: User description: "Màn Giao Hàng của app nhân viên làm lại theo bản mẫu đã duyệt. Hai tab: Đang giao (bên trái, mở app vào đây, chỉ đơn hôm nay) và Chờ liên hệ (bên phải). Số trên đầu đổi theo tab. Thẻ Đang giao 3 tầng, màu theo trạng thái, bấm thẻ mở chi tiết, giữ lâu kéo để đổi thứ tự. Gần trễ chớp vàng, trễ chớp đỏ, có số phút. Kéo xuống để làm mới, tự tải lại. Chốt tuyến chỉ ở tab Chờ liên hệ cho tuyến ngày mai."

Bản mẫu đã duyệt (2026-11-11): `specs/009-courier-home/mock/dang-giao.html`, ảnh `mock/dang-giao.png`. Feature này thay phần giao diện của Phase 4 (FR-003, FR-006 phần kéo, FR-014 phần nút lên xuống, FR-019) và phần thẻ của Phase 5; luồng dữ liệu (tuyến, chốt, chạy đơn, nhắc trễ) giữ nguyên.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Mở app thấy ngay đơn phải giao hôm nay (Priority: P1)

Sáng ra nhân viên mở app, vào thẳng tab **Đang giao** của **hôm nay**: thấy các đơn theo thứ tự đã chốt từ hôm trước, mỗi thẻ có màu theo trạng thái (chờ giao, đang giao, đã giao), giờ có mặt to ở góc phải, và đúng một hàng nút ở đáy: Gọi, Chỉ đường, Xuất phát hoặc Tới nơi. Trên đầu màn là ba số: Chờ giao, Đã giao, Trễ.

**Why this priority**: Đây là màn nhân viên nhìn nhiều nhất trong ngày giao; hiện tại app mở vào tab chờ của ngày mai và thẻ bị rối, nhân viên phải bấm nhiều mới tới việc cần làm.

**Independent Test**: Có 5 đơn hôm nay (1 đã tới, 1 đang chạy, 3 chưa xuất phát) và 2 đơn chờ liên hệ: mở app thấy tab Đang giao ngày hôm nay, 5 thẻ đúng màu, số trên đầu 4 · 1 · 0, thẻ đã giao không có hàng nút.

**Acceptance Scenarios**:

1. **Given** nhân viên đã đăng nhập, **When** mở app hoặc quay lại màn Giao Hàng, **Then** tab Đang giao được chọn, hiện tuyến của ngày hôm nay theo giờ Việt Nam; tab Đang giao nằm bên trái, Chờ liên hệ bên phải.
2. **Given** tab Đang giao, **When** xem một thẻ, **Then** thẻ có ba tầng: (a) số thứ tự, tên khách, mã đơn · gói, địa chỉ, giờ có mặt chữ lớn ở góc phải; (b) dòng trạng thái; (c) hàng nút Gọi · Chỉ đường · nút chính. Không còn dòng "Từ …", không còn nút Lên, Xuống, tay kéo.
3. **Given** đơn chưa xuất phát, **Then** thẻ màu chờ giao của bộ thiết kế gốc (nền xanh nhạt, chữ tối), dòng trạng thái "Chờ giao", nút chính Xuất phát; đơn chưa tới đầu tiên có Xuất phát nền xanh lá đặc khi không có đơn nào đang chạy, các đơn còn lại Xuất phát chỉ có viền.
4. **Given** đơn đang chạy, **Then** thẻ màu đang giao (xanh vừa), dòng "Đang giao · xuất phát HH:mm", nút chính Tới nơi.
5. **Given** đơn đã tới, **Then** thẻ màu đã giao (xanh đậm), nhãn nền xanh lá nhạt có dấu ✓ "Đã giao HH:mm · N km", không có hàng nút.
6. **Given** tab Đang giao, **Then** ba số trên đầu là Chờ giao (đơn hôm nay chưa tới, gồm cả đơn đang chạy), Đã giao (đơn hôm nay đã tới), Trễ (đơn hôm nay đã qua giờ hẹn mà chưa tới); ô Trễ nền trắng chữ đỏ khi lớn hơn 0.
7. **Given** hôm nay không có đơn nào trong tuyến, **Then** tab Đang giao báo "Hôm nay chưa có đơn giao" và gợi ý sang tab Chờ liên hệ.

---

### User Story 2 - Biết ngay đơn nào sắp trễ hoặc đã trễ (Priority: P1)

Đơn còn trong ngưỡng cảnh báo trễ (mặc định 30 phút, chỉnh ở Cài đặt) mà chưa tới thì cả thẻ chớp vàng, đầu thẻ ghi "Gần trễ ··· Còn N phút". Qua giờ hẹn mà chưa tới thì thẻ chuyển chớp đỏ, ghi "Trễ giờ ··· Trễ N phút". Số phút tự đổi mỗi phút.

**Why this priority**: Trễ giờ cúng là lỗi nặng nhất với khách; viền hay nhãn nhỏ không đủ gây chú ý khi nhân viên liếc nhanh lúc chạy xe.

**Independent Test**: Giờ hiện tại 09:00, đơn hẹn 09:10 chưa tới và đơn hẹn 08:50 chưa tới: thẻ 09:10 chớp vàng "Còn 10 phút", thẻ 08:50 chớp đỏ "Trễ 10 phút"; đợi qua 09:10 thì thẻ đầu tự chuyển đỏ, số Trễ trên đầu tăng 1.

**Acceptance Scenarios**:

1. **Given** đơn chưa tới có giờ hẹn T và bây giờ trong khoảng từ T trừ ngưỡng tới trước T, **Then** nền cả thẻ chớp giữa vàng nhạt và vàng đậm theo nhịp 0,6 giây, đầu thẻ có dải "Gần trễ" bên trái và "Còn N phút" bên phải, N làm tròn lên.
2. **Given** đơn chưa tới và bây giờ từ T trở đi, **Then** nền thẻ chớp giữa đỏ nhạt và đỏ theo nhịp 0,6 giây, dải "Trễ giờ" bên trái và "Trễ N phút" bên phải, N tối thiểu 1.
3. **Given** thẻ đang chớp, **Then** chữ trên thẻ chuyển màu tối và vẫn đạt tương phản 4,5:1 ở cả hai đầu nhịp chớp; dòng trạng thái vẫn ghi Chờ giao hoặc Đang giao.
4. **Given** thiết bị bật giảm chuyển động, **Then** thẻ không chớp mà đứng yên ở màu vàng hoặc đỏ.
5. **Given** màn đang mở, **When** qua mỗi phút, **Then** số phút cập nhật và thẻ tự chuyển Gần trễ sang Trễ đúng lúc tới giờ hẹn mà không cần tải lại.
6. **Given** đơn đã tới, không có giờ hẹn, hoặc còn xa hơn ngưỡng, **Then** thẻ không có dải và không chớp.

---

### User Story 3 - Bấm thẻ xem chi tiết, giữ lâu kéo để đổi thứ tự (Priority: P2)

Bấm vào thẻ (ngoài các nút) mở chi tiết đơn: số điện thoại, địa chỉ đầy đủ, giờ, gói, tiền cọc, quà tặng, ghi chú, và theo trạng thái: Hủy xuất phát, ảnh tới nơi, Sửa km. Giữ lâu một thẻ chưa giao rồi kéo để đổi thứ tự giao trong ngày.

**Why this priority**: Thẻ gọn đi nên thông tin phụ và thao tác ít dùng phải nằm ở chi tiết; nhân viên vẫn cần đổi thứ tự khi thực tế đường đi thay đổi.

**Independent Test**: Bấm thẻ đơn đang chạy mở chi tiết có Hủy xuất phát; giữ lâu thẻ đơn 4 kéo lên trên đơn 3, thứ tự đổi và được lưu, mở lại app vẫn đúng.

**Acceptance Scenarios**:

1. **Given** tab Đang giao, **When** chạm nhanh vào thẻ (không trúng nút), **Then** mở chi tiết đơn.
2. **Given** chi tiết đơn đang chạy, **Then** có Hủy xuất phát; chi tiết đơn đã tới có ảnh tới nơi và Sửa km như Phase 5.
3. **Given** thẻ chưa tới, **When** giữ lâu khoảng nửa giây, **Then** thẻ nhấc lên (rung nhẹ nếu máy hỗ trợ), kéo tới vị trí mới rồi thả thì thứ tự đổi; thẻ đã giao không nhấc được, và không thả được lên trên các thẻ đã giao.
4. **Given** nhân viên dùng trình đọc màn hình hoặc không kéo được, **Then** chi tiết đơn có Đưa lên trước và Đưa xuống sau để đổi thứ tự.
5. **Given** đổi thứ tự trong ngày giao, **Then** thứ tự mới được lưu lên máy chủ như thao tác đổi thứ tự của Phase 4, ghi được khi mất mạng và gửi khi có mạng; trang quản lý thấy thứ tự mới; Chỉ đường và Cả tuyến dùng thứ tự mới.

---

### User Story 4 - Tab Chờ liên hệ có chốt tuyến ngày mai (Priority: P2)

Tab Chờ liên hệ giữ thẻ chờ như Phase 4, số trên đầu là Chờ liên hệ · Đã liên hệ · Chưa gọi được. Đầu danh sách có ô "Tuyến ngày mai" ghi số đơn đã liên hệ và trạng thái chốt, kèm nút Chốt tuyến (khi chưa chốt hoặc cần chốt lại) và Xem tuyến để xem, sắp xếp trước khi chốt.

**Why this priority**: Việc chốt thuộc lúc chuẩn bị hôm trước, cùng lúc gọi khách; tab Đang giao của ngày giao không cần chốt nữa.

**Independent Test**: Có 3 đơn đã liên hệ cho ngày mai, chưa chốt: tab Chờ liên hệ có ô "Tuyến ngày mai 12/11 · 3 đơn đã liên hệ · Chưa chốt" và nút Chốt tuyến; bấm chốt thì ô hiện "Đã chốt"; bấm Đã liên hệ một đơn ngày mai nữa thì ô chuyển "Cần chốt lại".

**Acceptance Scenarios**:

1. **Given** tab Chờ liên hệ, **Then** ô ngày trên đầu ghi ngày mai (ngày gọi khách và chốt tuyến); số trên đầu là Chờ liên hệ (đơn được chia chưa liên hệ), Đã liên hệ (chỉ đơn từ ngày mai trở đi; đơn hôm nay thuộc tab Đang giao), Chưa gọi được; không còn chữ "Đã chia".
2. **Given** ngày mai có đơn đã liên hệ, **Then** đầu danh sách có ô Tuyến ngày mai với ngày, số đơn, trạng thái Chưa chốt, Đã chốt HH:mm, hoặc Cần chốt lại kèm lý do ngắn như Phase 4.
3. **Given** ô Tuyến ngày mai chưa chốt hoặc cần chốt lại, **When** bấm Chốt tuyến, **Then** chốt như Phase 4 (cần mạng); thành công thì nút biến mất và ô ghi Đã chốt.
4. **When** bấm Xem tuyến, **Then** mở danh sách tuyến ngày đó cùng kiểu thẻ Đang giao (không có Xuất phát vì chưa tới ngày), giữ lâu kéo để sắp xếp, có cảnh báo Sát giờ và Sai thứ tự giờ của Phase 4 giữa hai đơn liền nhau và từ cảnh báo mở được luồng từ chối với lý do gợi ý; có nút Chốt tuyến ở cuối danh sách.
5. **Given** có đơn đã liên hệ cho những ngày sau ngày mai, **Then** dưới ô ngày mai có dòng gọn cho từng ngày đó (ngày, số đơn, trạng thái), bấm vào mở Xem tuyến của ngày đó.
6. **Given** ngày mai chưa có đơn đã liên hệ, **Then** không hiện ô Tuyến ngày mai mà hiện một dòng báo: "Ngày mai dd/MM chưa có đơn", hoặc "Ngày mai dd/MM còn N đơn chờ liên hệ, gọi xong mới chốt được tuyến" khi ngày mai còn đơn chưa gọi.

---

### User Story 5 - Kéo xuống để làm mới, tự tải lại (Priority: P3)

Không còn nút làm mới. Ở đầu danh sách, nhân viên kéo xuống rồi thả để tải lại. App cũng tự tải lại khi mở lên, mỗi 2 phút khi đang mở màn Giao Hàng, và ngay khi có mạng trở lại. Mất mạng thì vẫn xem bản lưu kèm dòng "Đang xem dữ liệu lúc …".

**Why this priority**: Bỏ một nút nhỏ khó bấm và giảm việc nhân viên quên tải lại, dữ liệu trên máy luôn mới.

**Independent Test**: Kéo xuống ở đầu danh sách thấy vòng tải và dữ liệu mới; tắt mạng thấy dòng giờ bản lưu; bật mạng lại thì dòng này biến mất trong vòng 10 giây mà không phải thao tác.

**Acceptance Scenarios**:

1. **Given** danh sách đang ở đầu, **When** kéo xuống qua ngưỡng rồi thả, **Then** hiện chỉ báo đang tải và tải lại cả hai tab; kéo chưa qua ngưỡng thì không tải.
2. **Given** màn Giao Hàng đang mở và có mạng, **Then** app tự tải lại mỗi 2 phút; app ở nền thì không tải.
3. **Given** đang dùng bản lưu vì mất mạng, **When** có mạng trở lại, **Then** app tự tải lại và gửi các thao tác chờ.
4. **Given** mất mạng, **When** kéo để làm mới, **Then** báo chưa có mạng, vẫn giữ bản lưu và giờ của bản lưu.

---

### User Story 6 - Không còn thanh dưới đáy (Priority: P3)

Tab Đang giao không còn thanh Xem cả tuyến · Chốt tuyến ở đáy. Nút Cả tuyến nằm cạnh dòng ngày ở đầu danh sách.

**Independent Test**: Mở tab Đang giao không thấy thanh dưới đáy; bấm Cả tuyến mở bản đồ cả tuyến hôm nay theo thứ tự hiện tại như Phase 4.

**Acceptance Scenarios**:

1. **Given** tab Đang giao, **Then** dòng đầu danh sách là ngày (dương lịch và âm lịch) bên trái, nút Cả tuyến bên phải; không có thanh hành động ở đáy.
2. **When** bấm Cả tuyến, **Then** mở bản đồ theo FR-005 của Phase 4 với các đơn chưa tới của hôm nay theo thứ tự hiện tại.

### Edge Cases

- Qua nửa đêm khi app đang mở: tab Đang giao chuyển sang ngày mới ở lần tải kế tiếp, ô Tuyến ngày mai tính lại.
- Đơn đang chạy từ hôm trước chưa tới (quên bấm Tới nơi): vẫn hiện ở đầu tab Đang giao hôm nay với ngày hẹn ghi rõ, để nhân viên Tới nơi hoặc Hủy xuất phát.
- Tuyến hôm nay chưa chốt (nhân viên quên chốt hôm trước): tab Đang giao vẫn hiện đơn theo thứ tự hiện tại và vẫn chạy được; không có nút chốt ở tab này.
- Đơn bị chia cho người khác hoặc bị hủy trong ngày: biến khỏi tab Đang giao ở lần tải kế tiếp, kèm dòng báo của Phase 5 nếu đang chạy.
- Đang kéo thẻ thì dữ liệu tự tải lại: lần tải đó chờ tới khi thả thẻ.
- Đang chạm giữ thẻ mà lướt danh sách: chỉ cuộn, không nhấc thẻ.
- Màn 320 điểm và chữ 1,5 lần: hàng nút không tràn; nút Chỉ đường thu gọn còn biểu tượng nếu không đủ chỗ, vẫn có nhãn cho trình đọc màn hình.
- Đơn không có giờ hẹn: góc phải ghi "Chưa hẹn giờ", không bao giờ chớp.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Màn Giao Hàng có hai tab theo thứ tự Đang giao (trái) và Chờ liên hệ (phải). Mỗi lần mở app hoặc quay lại màn thì chọn Đang giao.
- **FR-002**: Tab Đang giao hiện tuyến của ngày hôm nay theo giờ Việt Nam; không có ô chọn ngày ở tab này. Dòng đầu danh sách là ngày (dương và âm lịch) và nút Cả tuyến.
- **FR-003**: Ô ngày và ba số trên đầu đổi theo tab: Đang giao ghi hôm nay với Chờ giao, Đã giao, Trễ (định nghĩa ở US1 kịch bản 6); Chờ liên hệ ghi ngày mai với Chờ liên hệ, Đã liên hệ (từ ngày mai trở đi), Chưa gọi được.
- **FR-004**: Thẻ ở tab Đang giao có ba tầng: thông tin, dòng trạng thái, hàng nút; không có dòng điểm đi "Từ …" và không có nút Lên, Xuống, tay kéo.
- **FR-005**: Màu thẻ theo bộ thiết kế gốc: chờ giao nền xanh nhạt chữ tối, đang giao xanh vừa chữ trắng, đã giao xanh đậm chữ trắng; đã giao có nhãn xanh lá nhạt ✓ ghi giờ tới và km; mọi màu luôn kèm chữ trạng thái.
- **FR-006**: Hàng nút: Gọi (icon điện thoại xanh lá như Phase 4), Chỉ đường (icon hình thoi như Phase 4, chặng từ đơn trước theo FR-004 Phase 4), nút chính Xuất phát hoặc Tới nơi (luật Xuất phát như Phase 5). Thẻ đã giao không có hàng nút.
- **FR-007**: Cảnh báo trễ trên thẻ theo US2: gần trễ chớp vàng, trễ chớp đỏ, nhịp 0,6 giây, dải ghi nhãn ở trái và số phút ở phải, cập nhật mỗi phút, ngưỡng gần trễ là cài đặt cảnh báo trễ của Phase 5; giảm chuyển động thì không chớp. Nhịp chớp không vượt 3 lần mỗi giây.
- **FR-008**: Chạm vào thẻ mở chi tiết đơn; chi tiết có đủ thông tin đơn, các thao tác theo trạng thái (Hủy xuất phát, ảnh, Sửa km) và Đưa lên trước, Đưa xuống sau cho đơn chưa tới.
- **FR-009**: Giữ lâu khoảng 0,5 giây trên thẻ chưa tới thì nhấc thẻ để kéo đổi thứ tự; đơn đã tới cố định ở đầu theo thứ tự tới. Đổi thứ tự lưu lên máy chủ như Phase 4 và ghi được khi mất mạng.
- **FR-010**: Chốt tuyến chỉ có ở tab Chờ liên hệ: ô Tuyến ngày mai (US4) và màn Xem tuyến. Tab Đang giao không có nút chốt và không có thanh hành động ở đáy.
- **FR-011**: Màn Xem tuyến của một ngày tới: thẻ cùng kiểu Đang giao nhưng không có nút chính, giữ lâu kéo để sắp xếp, cảnh báo Sát giờ và Sai thứ tự giờ (FR-009, FR-010 Phase 4), nút Chốt tuyến.
- **FR-012**: Bỏ nút làm mới; kéo xuống ở đầu danh sách để tải lại (US5). App tự tải lại khi mở, mỗi 2 phút khi màn đang mở và có mạng, và khi có mạng trở lại; không tải khi app ở nền.
- **FR-013**: Khi không tải được, app hiện bản lưu trên máy kèm giờ bản lưu như Phase 3 và Phase 4; không thêm bộ nhớ đệm phía máy chủ.
- **FR-014**: Giao diện theo bản mẫu đã duyệt; vùng bấm tối thiểu 44 điểm; không tràn ở màn 320 điểm và chữ 1,5 lần; mọi nút chỉ có icon có nhãn cho trình đọc màn hình.
- **FR-015**: Thông báo nhắc trễ trên máy, Xuất phát, Tới nơi, Hủy xuất phát, Sửa km, hàng chờ mất mạng và dòng báo đơn bị lấy lại của Phase 5 giữ nguyên hành vi.

### Key Entities

- **Thẻ đơn giao**: một đơn trong tuyến hôm nay, có trạng thái hiển thị Chờ giao, Đang giao hoặc Đã giao, và mức cảnh báo không có, Gần trễ hoặc Trễ kèm số phút. Không có dữ liệu mới; tính từ đơn, lượt chạy và cài đặt cảnh báo trễ đã có.
- **Ô tuyến ngày tới**: tóm tắt tuyến của một ngày sau hôm nay: ngày, số đơn đã liên hệ, trạng thái chốt và lý do cần chốt lại (dữ liệu tuyến của Phase 4).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Mở app tới lúc thấy đơn cần giao kế tiếp của hôm nay: 0 thao tác (trước đây phải chọn ngày và đổi tab).
- **SC-002**: Từ màn Giao Hàng, Xuất phát đơn kế tiếp trong 1 chạm và Gọi khách trong 1 chạm.
- **SC-003**: Trong thử với 5 người xem màn có 5 đơn (1 trễ, 1 gần trễ), cả 5 chỉ ra đúng đơn trễ và đơn gần trễ trong vòng 3 giây.
- **SC-004**: Số phút trên dải cảnh báo lệch giờ thật không quá 1 phút; thẻ chuyển Gần trễ sang Trễ chậm không quá 1 phút sau giờ hẹn.
- **SC-005**: Có mạng trở lại thì dữ liệu trên màn mới trong vòng 10 giây mà không cần thao tác.
- **SC-006**: Đổi thứ tự bằng giữ lâu kéo thành công ở lần thử đầu với ít nhất 4 trên 5 người thử; không có lần nào nhấc thẻ nhầm khi chỉ cuộn danh sách.
- **SC-007**: Màn 320 điểm chữ 1,5 lần: không chữ hoặc nút nào bị cắt hay tràn.

## Assumptions

- Chữ "Đã giao" trên thẻ dùng cho trạng thái Tới nơi của Phase 5 (đã tới nhà khách). Khi Phase 6 thêm báo hoàn thành và thu tiền, nhãn này sẽ được xem lại.
- "Chờ giao" trên đầu tính cả đơn đang chạy; "Trễ" chỉ đếm đơn đã qua giờ hẹn, không đếm gần trễ.
- Chỉ đơn chưa tới đầu tiên có Xuất phát nền đặc khi không có đơn đang chạy, như bản mẫu.
- Tab Đang giao chỉ xem hôm nay; ngày mai và các ngày sau xem qua Xem tuyến ở tab Chờ liên hệ; ngày đã qua không xem trên app (quản lý xem trên web).
- Chu kỳ tự tải lại 2 phút đủ mới cho quy mô hiện tại; không dùng Redis hay bộ nhớ đệm máy chủ vì không giúp được khi máy nhân viên mất mạng.
- Không đổi máy chủ hay trang quản lý, trừ khi lập plan thấy cần một trường tóm tắt cho ô tuyến ngày tới.
- Bộ thiết kế gốc và bản mẫu 11/11 là chuẩn giao diện; các icon điện thoại và Chỉ đường giữ như Phase 4.
