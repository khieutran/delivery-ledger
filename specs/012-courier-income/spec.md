# Feature Specification: Tab Thu nhập và tab Giao hàng của app nhân viên

**Feature Branch**: `012-courier-income`

**Created**: 2026-11-13

**Status**: Draft

**Input**: User description: "Phase 012: tab Thu nhập và tab Giao hàng của app nhân viên. (1) Hiện lại tab giữa Thu nhập (thiết kế Phase 004 đã duyệt, ẩn từ Phase 009), gộp với Chốt ca: trong tab có 2 tab con. Tab con Ngày: chi tiết theo từng ngày — ca hôm nay với ba số, nút Chốt ca, danh sách đơn hoàn thành trong ngày với công từng đơn; xem được ngày trước. Tab con Tháng: tổng quan cả tháng — số ngày làm, số đơn, phí đơn, phí km, tổng công, tổng tiền mặt đã nhận, danh sách các ca đã chốt kèm trạng thái. Tiền do máy chủ tính. Bỏ mục Ca làm ở tab Khác và màn Ca làm riêng nếu trùng. (2) Tab Đang giao đổi tên thành Giao hàng, chia hai mục Đang giao và Đã giao, tiêu đề nhỏ kèm số đơn, bấm để xổ xuống hoặc thu gọn; mặc định Đang giao mở, Đã giao đóng. Nút Chốt ca chỉ ở tab Thu nhập. Giữ nguyên tab Chờ liên hệ, thẻ đơn, kéo đổi thứ tự, kéo để làm mới."

## Bối cảnh

- Thanh tab đáy của app nhân viên hiện có hai tab: **Giao Hàng** và **Khác**. Tab **Thu Nhập** ở giữa có trong thiết kế đã duyệt (Phase 004) nhưng bị ẩn từ Phase 009, chờ Phase 6 có cách tính công thật.
- Phase 6 (011) đã có: công từng đơn do máy chủ tính, ca làm (ba số tiền mặt đã nhận, tiền công, tiền phải nộp), lịch sử ca có trạng thái Chờ đối soát / Đã đối soát. Ca làm hiện mở từ mục **Ca làm** ở tab Khác và từ nút **Chốt ca** ở đầu tab Đang giao khi đã giao hết.
- Trong màn Giao Hàng có hai tab trên: **Đang giao** (đơn hôm nay) và **Chờ liên hệ**. Tab Đang giao trộn đơn chưa giao xong và đơn đã hoàn thành trong một danh sách.
- Chủ dự án chốt ngày 2026-11-13: tab giữa tên **Thu nhập**, gồm hai tab con **Ngày** và **Tháng**; nút Chốt ca **chỉ** ở tab Thu nhập; tab Đang giao đổi tên **Giao hàng**, chia hai mục mở/đóng, mặc định Đang giao mở, Đã giao đóng.
- Sau khi xem bản mẫu (`mock/thu-nhap.html`), chủ dự án chốt thêm: tab Tháng làm theo thiết kế Thu Nhập Phase 004 (hàng chọn tháng, thẻ số liệu, **lịch tháng**, ngày đi làm tô tròn xanh, bấm ngày để xem chi tiết); **không thống kê tiền mặt, chuyển khoản** cho nhân viên (ngoài ba số của ca đang mở); **chỉ đơn đã vào ca đã chốt mới được tính** vào ngày làm và tổng tháng, đơn hoàn thành chưa chốt ca là "chờ chốt ca".

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Chốt ca và xem tiền của ngày ở tab Thu nhập (Priority: P1)

Cuối ngày nhân viên mở tab **Thu nhập** (tab giữa thanh đáy), tab con **Ngày** đang chọn hôm nay: đầu màn là công của ngày (ghi "chờ chốt ca" khi còn đơn chưa chốt), khối **Ca đang mở** với ba số tiền mặt đã nhận, tiền công, tiền phải nộp và nút **Chốt ca**, danh sách các đơn đã hoàn thành trong ngày kèm công từng đơn (tách phí đơn và phí km), và các ca đã chốt trong ngày. Chốt ca xong, ca hiện trong phần ca đã chốt. Nhân viên lùi về ngày trước để xem lại công của ngày đó.

**Why this priority**: Chốt ca là việc nhân viên phải làm mỗi ngày để nộp tiền; hiện nó nằm ở hai chỗ phụ (tab Khác, đầu tab Đang giao) nên khó tìm và không có chỗ xem lại tiền theo ngày.

**Independent Test**: Tài khoản thử có 2 đơn hôm nay đã hoàn thành (tiền mặt 1.000.000đ mỗi đơn, công 120.000đ và 100.000đ), không còn đơn đang giao → mở tab Thu nhập: tab con Ngày hiện hôm nay, ba số 2.000.000đ / 220.000đ / 1.780.000đ, hai đơn kèm công, nút Chốt ca bật; chốt → ca hiện "Chờ đối soát", ba số của ca mở về 0; bấm lùi một ngày → hiện công và đơn của hôm qua.

**Acceptance Scenarios**:

1. **Given** nhân viên đã đăng nhập, **When** nhìn thanh tab đáy, **Then** có ba tab theo thứ tự Giao Hàng, Thu nhập, Khác; mở app vẫn vào Giao Hàng.
2. **Given** mở tab Thu nhập, **Then** có hai tab con Ngày (chọn sẵn, ngày hôm nay) và Tháng.
3. **Given** tab con Ngày của hôm nay, **Then** hiện ca đang mở với ba số tiền mặt đã nhận, tiền công, tiền phải nộp; số phải nộp âm thì ghi "Công ty trả bạn" và số dương tương ứng; các số do máy chủ tính.
4. **Given** tab con Ngày, **Then** liệt kê các đơn đã hoàn thành của ngày đó: mã đơn, tên khách, công của đơn và phần tách (đơn đầu/đơn sau, phí km kèm số km); không ghi cách trả hay tiền thu; đơn hoàn thành mà máy chủ chưa nhận thì ghi "công tính sau khi gửi"; ngày còn đơn chưa chốt ca thì có nhãn "chờ chốt ca".
5. **Given** hôm nay có ít nhất một đơn hoàn thành chưa vào ca, mọi bản hoàn thành đã gửi lên máy chủ và tab Giao hàng không còn đơn đang giao, **When** bấm Chốt ca và xác nhận, **Then** ca được chốt như Phase 6 (ba số khóa lại, ca có trạng thái Chờ đối soát); ngược lại nút tắt kèm lý do ("Còn N đơn đang giao", "Còn N đơn chưa gửi", "Chưa có đơn hoàn thành").
6. **Given** tab con Ngày, **When** bấm lùi hoặc tiến ngày (không tiến quá hôm nay), **Then** hiện các ca đã chốt và các đơn hoàn thành của ngày đó; ngày đã qua không có nút Chốt ca.
7. **Given** mất mạng, **Then** tab con Ngày của hôm nay vẫn hiện số đã tải gần nhất kèm dòng báo chưa có mạng; Chốt ca tắt.
8. **Given** mở tab con Tháng và bấm một ngày trên lịch, **Then** chuyển sang tab con Ngày của ngày đó.

---

### User Story 2 - Tổng quan thu nhập cả tháng bằng lịch (Priority: P2)

Nhân viên mở tab con **Tháng** (theo thiết kế Thu Nhập Phase 004): đầu màn là tổng công của tháng, hàng chọn tháng, thẻ số liệu (ngày làm, đơn hàng, phí đơn, phí km), **lịch tháng** trong đó ngày đã chốt ca tô tròn xanh, ngày có đơn hoàn thành chưa chốt ca viền nét đứt; bấm một ngày để xem chi tiết. Dưới lịch là các ca đã chốt trong tháng kèm trạng thái đối soát. Chỉ đơn đã vào ca đã chốt mới được tính.

**Why this priority**: Nhân viên được trả công theo tháng; cần một chỗ đối chiếu nhanh ngày nào đã làm và được bao nhiêu. Không chặn việc giao và chốt ca hằng ngày.

**Independent Test**: Tài khoản thử tháng 11/2026 có ca đã chốt ngày 11/11 (5 đơn, công 520.000đ) và 12/11 (2 đơn, công 220.000đ), hôm nay 13/11 có 2 đơn hoàn thành chưa chốt ca (công 231.000đ) → tab con Tháng 11: tổng công 740.000đ, 2 ngày làm, 7 đơn; lịch: 11 và 12 tròn xanh, 13 viền nét đứt; ô "Chờ chốt ca: 2 đơn · công tạm 231.000đ"; chốt ca hôm nay → 13 thành tròn xanh, tổng thành 971.000đ, 3 ngày làm, 9 đơn; bấm ngày 11 → tab con Ngày của 11/11.

**Acceptance Scenarios**:

1. **Given** tab con Tháng, **Then** đầu màn ghi "Tổng tháng N" và tổng công của tháng đang chọn; có hàng chọn tháng (các tháng gần đây, tháng đang chọn tô đậm, tháng sau tháng hiện tại không bấm được) và chọn năm.
2. **Given** một tháng, **Then** thẻ số liệu hiện số ngày làm, số đơn, tổng phí đơn, tổng phí km; chỉ tính đơn đã vào ca đã chốt; mọi số do máy chủ cộng; không có tiền mặt, chuyển khoản hay tip.
3. **Given** lịch tháng (tuần bắt đầu thứ Hai, có ngày mờ của tháng trước/sau), **Then** ngày có ít nhất một đơn trong ca đã chốt tô tròn xanh đặc; ngày chỉ có đơn hoàn thành chưa chốt ca viền xanh nét đứt; hôm nay có vòng nổi bật; có chú thích ba kiểu.
4. **Given** bấm một ngày tô xanh hoặc viền nét đứt, **Then** chuyển sang tab con Ngày của ngày đó; ngày không đi làm không bấm được.
5. **Given** có đơn hoàn thành chưa chốt ca trong tháng, **Then** có ô "Chờ chốt ca: N đơn · công tạm X" và câu "Chốt ca xong mới cộng vào tháng"; các đơn đó không cộng vào tổng và thẻ số liệu.
6. **Given** một tháng, **Then** liệt kê các ca đã chốt trong tháng, mới nhất trước: ngày, giờ chốt, số đơn, công, trạng thái Chờ đối soát / Đã đối soát; bấm một ca để xem ngày đó.
7. **Given** tháng chưa có ca nào, **Then** tổng bằng 0, lịch không tô ngày nào (trừ ngày chờ chốt ca nếu có) và ghi "Chưa chốt ca nào trong tháng".

---

### User Story 3 - Tab Giao hàng chia Đang giao và Đã giao (Priority: P1)

Trong màn Giao Hàng, tab trên trước đây tên **Đang giao** đổi thành **Giao hàng**. Danh sách chia hai mục có tiêu đề nhỏ kèm số đơn: **Đang giao** (đơn hôm nay chưa hoàn thành) và **Đã giao** (đơn hôm nay đã hoàn thành). Bấm tiêu đề để xổ xuống hoặc thu gọn. Mỗi lần mở app, Đang giao mở, Đã giao thu gọn.

**Why this priority**: Đơn đã giao xen giữa đơn chưa giao làm nhân viên phải cuộn qua; tách ra giúp tập trung vào việc còn lại. Đi cùng User Story 1 vì nút Chốt ca rời khỏi tab này.

**Independent Test**: Tài khoản thử có 3 đơn hôm nay chưa hoàn thành và 2 đơn đã hoàn thành → mở app: tab trên ghi "Giao hàng (5)", mục "Đang giao · 3" mở với 3 thẻ, mục "Đã giao · 2" thu gọn; bấm "Đã giao" thấy 2 thẻ Hoàn thành; hoàn thành thêm một đơn → số đổi thành 2 và 3, thẻ chuyển sang mục Đã giao; không có nút Chốt ca trên tab.

**Acceptance Scenarios**:

1. **Given** màn Giao Hàng, **Then** hai tab trên là **Giao hàng** và **Chờ liên hệ**; mở app hoặc quay lại màn thì chọn Giao hàng; số trên tab Giao hàng là tổng đơn hôm nay như trước.
2. **Given** tab Giao hàng, **Then** có mục **Đang giao · N** gồm các đơn hôm nay chưa Hoàn thành (chờ giao, đang tới, đã tới), theo thứ tự tuyến như hiện tại, và mục **Đã giao · M** gồm các đơn hôm nay đã Hoàn thành (kể cả bản chưa đồng bộ), theo giờ hoàn thành.
3. **Given** mở app, **Then** mục Đang giao mở, mục Đã giao thu gọn; bấm tiêu đề mục để đổi; trạng thái mở/đóng không lưu sang lần mở app sau.
4. **Given** một đơn vừa hoàn thành, **Then** thẻ rời mục Đang giao sang mục Đã giao và hai số cập nhật ngay, kể cả khi mất mạng.
5. **Given** mục Đang giao trống, **Then** hiện câu "Đã giao hết đơn hôm nay" (không có nút Chốt ca; chốt ca ở tab Thu nhập).
6. **Given** tab Giao hàng, **Then** thẻ đơn, giữ lâu kéo đổi thứ tự (trong mục Đang giao), kéo xuống để làm mới, ba số đầu màn (Chờ giao · Đã giao · Trễ), dòng ngày và nút Cả tuyến giữ như hiện tại.

---

### User Story 4 - Gọn lại chỗ cũ của Ca làm (Priority: P3)

Ca làm chỉ còn ở tab Thu nhập: bỏ mục **Ca làm** ở tab Khác và nút **Chốt ca** ở đầu tab Đang giao; màn Ca làm riêng không còn đường vào nào khác thì bỏ.

**Why this priority**: Tránh hai chỗ làm cùng một việc; làm sau cùng vì phụ thuộc User Story 1.

**Independent Test**: Tab Khác không còn mục Ca làm; tab Giao hàng không còn nút Chốt ca khi đã giao hết; chốt ca vẫn làm được ở tab Thu nhập.

**Acceptance Scenarios**:

1. **Given** tab Khác, **Then** không có mục Ca làm; các mục khác giữ nguyên.
2. **Given** tab Giao hàng đã giao hết đơn hôm nay, **Then** không có nút Chốt ca; nút Cả tuyến giữ nguyên chỗ.

### Edge Cases

- Nhân viên chốt ca rồi được chia thêm đơn trong ngày: giao xong chốt ca thứ hai; tab con Ngày hiện cả hai ca đã chốt của ngày và ca đang mở.
- Đơn hoàn thành lúc mất mạng: hiện ở mục Đã giao và tab con Ngày ngay, công ghi "công tính sau khi gửi", Chốt ca tắt với lý do "Còn N đơn chưa gửi".
- Đơn của ngày trước chưa hoàn thành vẫn nằm trong tab Giao hàng (như Phase 6 đang tính "đơn đang giao" theo ngày giao ≤ hôm nay) và chặn Chốt ca.
- Ca chốt sau nửa đêm: ca thuộc ngày theo giờ chốt (giờ Việt Nam); đơn thuộc ngày theo ngày giao.
- Công một đơn thay đổi sau khi xem (quản lý sửa km trước khi chốt ca): kéo để làm mới hoặc mở lại tab thì thấy số mới.
- Tháng có đơn mà chưa có ca nào: phần ca đã chốt ghi "Chưa chốt ca nào trong tháng", tổng bằng 0, ngày có đơn hiện viền nét đứt.
- Một ngày có ca đã chốt và thêm đơn hoàn thành chưa chốt (đơn phát sinh cuối ngày): ngày tô tròn xanh; đơn chưa chốt nằm trong ô Chờ chốt ca và chưa cộng vào tháng.
- Đơn giao ngày 31 nhưng chốt ca sau nửa đêm (ngày 1 tháng sau): đơn tính vào tháng của ngày giao.
- Màn 320 điểm, chữ phóng 1,5 lần: tiêu đề mục, ba số, tab con không tràn.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Thanh tab đáy của app nhân viên có ba tab theo thứ tự Giao Hàng, Thu nhập, Khác; mở app chọn Giao Hàng.
- **FR-002**: Tab Thu nhập có hai tab con Ngày và Tháng; mở tab chọn Ngày, ngày hôm nay (giờ Việt Nam).
- **FR-003**: Tab con Ngày của hôm nay hiện ca đang mở với ba số tiền mặt đã nhận, tiền công, tiền phải nộp do máy chủ tính; số âm ghi "Công ty trả bạn". Đây là chỗ duy nhất trong tab Thu nhập có tiền mặt.
- **FR-004**: Tab con Ngày liệt kê đơn đã hoàn thành của ngày (theo ngày giao): mã, khách, công và phần tách phí đơn/phí km; không có cách trả hay tiền thu; đơn chưa gửi ghi "công tính sau khi gửi"; ngày còn đơn chưa chốt ca có nhãn "chờ chốt ca".
- **FR-005**: Nút Chốt ca ở tab con Ngày của hôm nay, giữ đúng điều kiện và lý do tắt của Phase 6 (ít nhất 1 đơn hoàn thành chưa vào ca; không còn đơn đang giao; không còn bản hoàn thành chờ gửi), hỏi lại trước khi chốt; chốt ca chỉ có ở đây.
- **FR-006**: Tab con Ngày lùi/tiến được theo ngày, không quá hôm nay; ngày khác hôm nay hiện các ca đã chốt trong ngày (theo giờ chốt) và đơn hoàn thành của ngày, không có nút Chốt ca.
- **FR-007**: Tab con Tháng hiện, cho tháng đang chọn (mặc định tháng hiện tại, chọn qua hàng tháng và năm, không quá tháng hiện tại): tổng công, số ngày làm, số đơn, tổng phí đơn, tổng phí km; **chỉ tính đơn đã vào ca đã chốt**; số đơn và công tạm của đơn hoàn thành chưa chốt ca hiện riêng ở ô Chờ chốt ca; mọi số do máy chủ cộng (nguyên tắc III); không có tiền mặt hay chuyển khoản.
- **FR-008**: Tab con Tháng có lịch tháng (tuần bắt đầu thứ Hai): ngày đã chốt ca tô tròn xanh đặc, ngày chỉ có đơn chờ chốt ca viền nét đứt, hôm nay có vòng nổi bật; bấm ngày có đơn mở tab con Ngày của ngày đó. Dưới lịch liệt kê các ca đã chốt trong tháng, mới nhất trước: ngày, giờ chốt, số đơn, công, trạng thái Chờ đối soát / Đã đối soát.
- **FR-009**: Trong màn Giao Hàng, tab trên "Đang giao" đổi tên thành "Giao hàng"; tab Chờ liên hệ giữ nguyên.
- **FR-010**: Tab Giao hàng chia hai mục có tiêu đề nhỏ kèm số đơn: Đang giao (đơn chưa Hoàn thành, thứ tự tuyến) và Đã giao (đơn đã Hoàn thành, kể cả chờ gửi, theo giờ hoàn thành); bấm tiêu đề để mở/thu gọn; mỗi lần mở app Đang giao mở, Đã giao thu gọn.
- **FR-011**: Bỏ nút Chốt ca ở tab Giao hàng và mục Ca làm ở tab Khác; khi mục Đang giao trống hiện "Đã giao hết đơn hôm nay".
- **FR-012**: Kéo đổi thứ tự chỉ áp dụng trong mục Đang giao; thẻ đơn, kéo để làm mới, ba số đầu màn, dòng ngày, nút Cả tuyến giữ như Phase 009–011.
- **FR-013**: Tab Thu nhập chịu được mất mạng như phần còn lại của app: hiện dữ liệu đã tải gần nhất kèm báo chưa có mạng; kéo xuống để làm mới.
- **FR-014**: Chỉ nhân viên xem được thu nhập của chính mình; quản lý không gọi được phần dữ liệu này (phân quyền ở máy chủ).
- **FR-015**: Không có chữ hay ô nhập tip ở bất kỳ màn nào (giữ quyết định Phase 6).

### Key Entities

- **Ngày làm việc của nhân viên**: một ngày (giờ Việt Nam); gồm các đơn hoàn thành có ngày giao là ngày đó, các ca chốt trong ngày, và (với hôm nay) ca đang mở.
- **Tổng hợp tháng**: theo nhân viên và tháng; chỉ đơn đã vào ca đã chốt: số ngày làm, số đơn, tổng phí đơn, tổng phí km, tổng công; riêng phần chờ chốt ca: số đơn, công tạm; trạng thái từng ngày (đã chốt / chờ chốt); danh sách ca đã chốt.
- **Ca làm, công giao, bản hoàn thành**: đã có từ Phase 6, không đổi cách tính.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Từ màn chính, nhân viên tới được nút Chốt ca trong 1 lần chạm (chạm tab Thu nhập).
- **SC-002**: Các số ở tab con Ngày và Tháng khớp với tính tay từ danh sách đơn và ca trong 100% trường hợp thử (gồm ngày có hai ca, tiền mặt nhỏ hơn công, đơn chưa chốt ca không cộng vào tháng, chốt ca xong thì cộng vào).
- **SC-003**: Mở tab Giao hàng với 20 đơn hôm nay, nhân viên thấy ngay các đơn chưa giao mà không phải cuộn qua đơn đã giao.
- **SC-004**: Hoàn thành một đơn (kể cả khi mất mạng) thì số của hai mục Đang giao / Đã giao và tab con Ngày cập nhật trong 1 giây; chốt ca xong thì ngày trên lịch đổi sang tròn xanh và tổng tháng tăng ngay khi máy chủ xác nhận.
- **SC-005**: Màn 320 điểm với chữ phóng 1,5 lần: tab Thu nhập và tab Giao hàng không tràn chữ.

## Assumptions

- Ngày của đơn là ngày giao (như Phase 6 tính công và đơn đầu tuyến); ngày của ca là ngày theo giờ chốt; mọi ngày theo giờ Việt Nam.
- "Số ngày làm" là số ngày (theo ngày giao) có ít nhất một đơn nằm trong ca đã chốt.
- Tab con Ngày chuyển ngày bằng nút lùi/tiến; lịch tháng nằm ở tab con Tháng. Hàng chọn tháng hiện 6 tháng gần nhất; năm chọn ở đầu màn.
- Ba số đầu màn Giao Hàng (Chờ giao · Đã giao · Trễ) giữ nguyên dù trùng một phần với số của hai mục.
- Màn Ca làm riêng của Phase 6 được thay bằng tab Thu nhập; không đổi API chốt ca của Phase 6.
- Dữ liệu thử là dữ liệu giả; không đổi trang quản lý trong phase này.
- Bản mẫu đã duyệt: `specs/012-courier-income/mock/thu-nhap.html` (số trong bản mẫu do trang tự cộng chỉ để minh họa).
