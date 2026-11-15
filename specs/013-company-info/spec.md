# Feature Specification: Tra cứu gói, mẫu bày trí, công ty và thông báo công ty

**Feature Branch**: `013-company-info`

**Created**: 2026-11-14

**Status**: Draft

**Input**: User description: "Phase 9 (theo docs/master-plan.md): thông tin gói, mẫu bày trí, thông tin công ty và thông báo công ty cho nhân viên tra cứu. Quản lý (trang web) đã có Bảng giá và mẫu (gói, mẫu bày trí) và Cài đặt (thông tin công ty). Phase này cho nhân viên (app Android) xem được: danh sách gói kèm hàng hóa trong gói, mẫu bày trí (tên, ảnh, hướng dẫn bày trí), thông tin công ty (tên, địa chỉ, số điện thoại), và các thông báo công ty do quản lý đăng (tiêu đề, nội dung, ngày đăng; nhân viên nhận thông báo đẩy khi có thông báo mới, có dấu chưa đọc). Từ chi tiết đơn, nhân viên mở nhanh được gói và mẫu bày trí của đơn đó. Xem được khi mất mạng bằng bản đã tải gần nhất. Quản lý đăng, sửa, gỡ thông báo trên trang web. Dữ liệu giả, không tên thật, không logo thật."

## Bối cảnh

- Trang quản lý đã có mục **Bảng giá và mẫu**: gói (tên, giá) và mẫu bày trí (tên, danh sách hàng hóa: tên, đơn vị, số lượng, ghi chú).
- Mục **Cài đặt** đã có tên và địa chỉ công ty.
- Khi tạo đơn, hàng hóa của mẫu bày trí được chép vào đơn.
- Nhân viên giao hàng hiện chỉ thấy tên gói, tên mẫu và hàng hóa của từng đơn. Họ chưa tra cứu được mẫu bày trí trông thế nào, cách bày ra sao, gọi công ty số nào, hay công ty vừa thông báo gì.

**Quyết định của chủ dự án (2026-11-14):**
- Mỗi gói có **hàng hóa chuẩn**. Khách đặt có thể thêm hoặc bớt món, nên hàng hóa của từng đơn = hàng chuẩn của gói, cộng món thêm, trừ món bớt.
- Nhân viên xem đơn thấy đúng hàng hóa của đơn và biết món nào khác chuẩn, để soạn hàng trước khi đi giao.
- **Hàng hóa của đơn lấy từ gói.** Mẫu bày trí chỉ còn là cách bày: ảnh và hướng dẫn. Danh sách hàng hóa trong mẫu bị bỏ.
- Quản lý **không cần biết ai đã đọc** thông báo. Nhân viên vẫn có dấu chưa đọc.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Hàng hóa chuẩn của gói và phần thêm, bớt của từng đơn (Priority: P1)

Quản lý nhập hàng hóa chuẩn cho từng gói. Khi tạo đơn và chọn gói, danh sách hàng hóa của đơn tự điền từ hàng chuẩn của gói; quản lý thêm, bớt, đổi số lượng theo yêu cầu khách. Nhân viên mở đơn thấy đủ hàng cần soạn, món thêm, món bớt hay đổi số lượng được đánh dấu rõ so với chuẩn.

**Why this priority**: Nhân viên soạn hàng trước khi đi giao. Thiếu món hay mang dư là phải quay về, trễ giờ khách.

**Independent Test**:
1. Quản lý nhập hàng chuẩn cho "Gói 1": Trái cây 1 mâm, Hoa cúng 1 bình, Nhang đèn 1 bộ.
2. Tạo đơn Gói 1, thêm "Xôi 1 đĩa", bỏ "Hoa cúng", đổi Trái cây thành 2 mâm.
3. Nhân viên mở đơn: thấy Trái cây 2 mâm (ghi "đổi từ 1"), Nhang đèn 1 bộ, Xôi 1 đĩa (ghi "thêm"), Hoa cúng gạch ngang (ghi "bớt").

**Acceptance Scenarios**:

1. **Given** quản lý ở mục Bảng giá và mẫu, **When** mở một gói, **Then** thêm, sửa, xóa, sắp thứ tự được các món hàng chuẩn (tên, đơn vị, số lượng, ghi chú).
2. **Given** quản lý tạo đơn mới, **When** chọn "Gói 1", **Then** danh sách hàng hóa của đơn tự điền đúng hàng chuẩn của Gói 1.
3. **Given** quản lý đã sửa hàng hóa của đơn rồi đổi sang gói khác, **When** chọn gói mới, **Then** trang hỏi lại trước khi thay danh sách hàng bằng hàng chuẩn của gói mới.
4. **Given** đơn có món thêm, món bớt và món đổi số lượng so với chuẩn, **When** nhân viên mở chi tiết đơn, **Then** khung Hàng hóa hiện món thêm có nhãn "thêm", món bớt gạch ngang có nhãn "bớt", món đổi số lượng ghi số chuẩn cũ ("đổi từ 1"); dòng tóm tắt ghi "Gói 1 · thêm 1, bớt 1, đổi 1".
5. **Given** đơn đúng chuẩn, **Then** khung Hàng hóa ghi "Đúng chuẩn Gói 1", không có nhãn nào.
6. **Given** quản lý sửa hàng chuẩn của gói sau khi đơn đã tạo, **Then** hàng hóa của đơn đó không đổi; phần so sánh vẫn theo hàng chuẩn lúc tạo đơn.
7. **Given** nhập đơn từ Excel hoặc dán tin nhắn có tên gói, **Then** hàng hóa điền từ hàng chuẩn của gói như khi tạo tay.

---

### User Story 2 - Xem mẫu bày trí của đơn ngay tại nơi giao (Priority: P1)

Nhân viên tới nhà khách, mở chi tiết đơn, bấm vào tên mẫu bày trí để xem ảnh mẫu và hướng dẫn bày trí từng bước. Mất mạng vẫn xem được bản đã tải.

**Why this priority**: Đây là lúc nhân viên cần tra cứu nhất: bày sai mẫu thì khách phàn nàn, phải gọi về công ty hỏi. Tiết kiệm thời gian ngay trong ca giao.

**Independent Test**:
1. Quản lý thêm ảnh và hướng dẫn cho một mẫu.
2. Nhân viên mở một đơn dùng mẫu đó, bấm tên mẫu: thấy ảnh và hướng dẫn.
3. Tắt mạng, mở lại: vẫn thấy.

**Acceptance Scenarios**:

1. **Given** đơn dùng mẫu "Cúng xe mới" có 2 ảnh và hướng dẫn, **When** nhân viên bấm tên mẫu trong chi tiết đơn, **Then** mở màn mẫu bày trí với ảnh (phóng to được) và các bước hướng dẫn.
2. **Given** nhân viên đã mở mẫu này một lần khi có mạng, **When** mất mạng và mở lại, **Then** vẫn thấy ảnh và hướng dẫn, kèm dòng "Chưa có mạng · số liệu lúc HH:mm".
3. **Given** mẫu chưa có ảnh hay hướng dẫn, **When** nhân viên mở, **Then** thấy dòng "Chưa có ảnh hay hướng dẫn cho mẫu này", không báo lỗi.

---

### User Story 3 - Thông báo công ty (Priority: P1)

Quản lý đăng thông báo (ví dụ "Từ 20/11 đổi giờ nhận hàng sang 7:00") trên trang web. Mọi nhân viên nhận thông báo đẩy, thấy dấu chưa đọc trong app, mở ra đọc. Quản lý sửa hoặc gỡ được thông báo.

**Why this priority**: Hiện công ty báo việc qua tin nhắn ngoài, dễ trôi. Có kênh trong app thì nhân viên không bỏ sót.

**Independent Test**:
1. Quản lý đăng một thông báo.
2. Máy nhân viên nhận thông báo đẩy; tab Khác hiện số chưa đọc.
3. Mở đọc thì dấu chưa đọc mất.
4. Quản lý gỡ thì thông báo biến mất khỏi app.

**Acceptance Scenarios**:

1. **Given** quản lý ở mục Thông báo trên trang web, **When** nhập tiêu đề, nội dung rồi bấm Đăng, **Then** thông báo xuất hiện trong danh sách của quản lý với ngày đăng, và mọi nhân viên đang hoạt động nhận thông báo đẩy "Thông báo mới" kèm tiêu đề thông báo.
2. **Given** nhân viên có 2 thông báo chưa đọc, **When** mở app, **Then** tab Khác và mục Thông báo hiện số 2; thông báo chưa đọc in đậm, mới nhất ở trên.
3. **Given** nhân viên mở một thông báo, **Then** thông báo đó thành đã đọc trên mọi máy của nhân viên đó, số chưa đọc giảm.
4. **Given** quản lý sửa nội dung một thông báo đã đăng, **Then** nhân viên thấy nội dung mới kèm chữ "đã sửa"; không gửi thông báo đẩy lần nữa.
5. **Given** quản lý gỡ một thông báo, **Then** nhân viên không còn thấy nó, kể cả bản đã lưu trên máy sau lần tải kế tiếp.
6. **Given** nhân viên bấm vào thông báo đẩy, **Then** app mở thẳng thông báo đó.

---

### User Story 4 - Tra cứu gói và mẫu bày trí (Priority: P2)

Nhân viên vào tab Khác > Gói và mẫu để xem toàn bộ gói đang bán (tên, giá, hàng chuẩn) và tất cả mẫu bày trí (ảnh, hướng dẫn), không cần mở đơn.

**Why this priority**: Giúp nhân viên mới làm quen và trả lời khách khi được hỏi. Không gấp bằng xem mẫu của đơn đang giao.

**Independent Test**: Mở tab Khác > Gói và mẫu, thấy đủ gói đang bán theo thứ tự quản lý sắp, bấm một mẫu thì ra cùng màn như ở US2.

**Acceptance Scenarios**:

1. **Given** quản lý có 7 gói đang bán và 1 gói đã ngưng, **When** nhân viên mở Gói và mẫu, **Then** thấy 7 gói theo thứ tự quản lý sắp, mỗi gói có tên và giá; gói đã ngưng không hiện.
2. **Given** danh sách mẫu, **When** nhân viên gõ "xe" vào ô tìm, **Then** chỉ còn các mẫu có chữ "xe" trong tên (không phân biệt dấu, hoa thường).
3. **Given** một gói, **When** nhân viên bấm vào, **Then** thấy tên, giá và hàng chuẩn của gói (tên, đơn vị, số lượng, ghi chú).

---

### User Story 5 - Thông tin công ty (Priority: P3)

Nhân viên xem tên, địa chỉ, số điện thoại công ty; bấm số để gọi, bấm địa chỉ để mở chỉ đường.

**Why this priority**: Ít dùng nhưng cần khi có việc gấp (quên hàng, gặp sự cố).

**Independent Test**: Quản lý nhập số điện thoại ở Cài đặt. Nhân viên mở tab Khác > Công ty thấy đủ ba thông tin; bấm số thì mở trình gọi điện với số đó.

**Acceptance Scenarios**:

1. **Given** quản lý đã nhập tên, địa chỉ, số điện thoại ở Cài đặt, **When** nhân viên mở Công ty, **Then** thấy cả ba; bấm số thì mở trình gọi điện, bấm địa chỉ thì mở chỉ đường.
2. **Given** chưa nhập số điện thoại, **Then** dòng số điện thoại ghi "Chưa có", không bấm được.
3. **Given** quản lý nhập số điện thoại sai định dạng, **When** lưu, **Then** trang báo lỗi ngay ở ô đó, không lưu.

---

### Edge Cases

- Đơn tạo trước phase này (hàng hóa chép từ mẫu, chưa có hàng chuẩn của gói lúc tạo): hiện hàng hóa như cũ, không có nhãn thêm, bớt, không ghi "Đúng chuẩn".
- Gói chưa có hàng chuẩn: tạo đơn thì danh sách hàng để trống, quản lý tự nhập; nhân viên thấy hàng của đơn, không có nhãn so sánh.
- Gói bị ngưng trong khi còn đơn dùng nó: đơn vẫn hiện tên gói và hàng hóa bình thường; bấm gói trong chi tiết đơn mở hàng chuẩn đã lưu cùng đơn. Đơn cũ không có bản lưu mà gói đã ngưng thì dòng gói không bấm được.
- Mẫu bày trí bị ngưng trong khi vẫn còn đơn dùng nó: chi tiết đơn vẫn mở được mẫu (bản tra cứu), danh sách Gói và mẫu không hiện mẫu đó.
- Ảnh mẫu lớn hoặc nhiều: mỗi ảnh tối đa 3 MB; app chỉ tải ảnh của mẫu đang mở và lưu lại để xem khi mất mạng. Ảnh chưa tải lúc có mạng thì khi mất mạng hiện ô "Ảnh chưa tải".
- Quản lý gỡ thông báo khi nhân viên đang đọc: lần tải sau thông báo biến mất, không lỗi.
- Thông báo rất dài: hiện đủ, cuộn được, không cắt chữ.
- Nhân viên mới tạo tài khoản sau khi thông báo đã đăng: vẫn thấy các thông báo đang còn (chưa gỡ), đều là chưa đọc.
- Tài khoản nhân viên bị khóa: không nhận thông báo đẩy.
- Màn 320 điểm, chữ phóng 1,5 lần: các màn mới không tràn chữ.

## Requirements *(mandatory)*

### Functional Requirements

**Hàng chuẩn của gói và hàng hóa của đơn**

- **FR-001**: Quản lý thêm, sửa, xóa, sắp thứ tự được hàng chuẩn của mỗi gói (tên, đơn vị, số lượng là số nguyên dương, ghi chú tùy chọn), tối đa 40 món mỗi gói.
- **FR-002**: Tạo đơn (nhập tay, dán tin nhắn, nhập Excel) và chọn gói thì hàng hóa của đơn tự điền từ hàng chuẩn của gói; đổi gói sau khi đã sửa hàng thì hỏi lại trước khi thay. Quản lý vẫn thêm, bớt, đổi số lượng được trên từng đơn.
- **FR-003**: Mỗi đơn giữ lại bản hàng chuẩn của gói tại lúc tạo, để so sánh không đổi khi quản lý sửa hàng chuẩn của gói về sau.
- **FR-004**: Chi tiết đơn trên app nhân viên và trang quản lý đánh dấu từng món so với hàng chuẩn: "thêm", "bớt" (gạch ngang), "đổi từ N"; kèm dòng tóm tắt số món thêm, bớt, đổi, hoặc "Đúng chuẩn <tên gói>".
- **FR-005**: Mẫu bày trí không còn danh sách hàng hóa. Trang quản lý bỏ phần nhập hàng hóa của mẫu; tạo đơn không còn lấy hàng từ mẫu. Hàng hóa của các đơn đã tạo giữ nguyên.

**Mẫu bày trí (quản lý)**

- **FR-006**: Quản lý thêm được tối đa 6 ảnh cho mỗi mẫu bày trí, sắp được thứ tự, và xóa được từng ảnh. Ảnh chỉ nhận JPEG hoặc PNG, mỗi ảnh tối đa 3 MB (đủ nhẹ để nhân viên tải bằng 4G; xem research R3).
- **FR-007**: Quản lý nhập được hướng dẫn bày trí cho mỗi mẫu, dạng các bước có thứ tự (mỗi bước một dòng chữ, tối đa 20 bước, mỗi bước tối đa 300 ký tự).

**Mẫu bày trí và gói (nhân viên)**

- **FR-008**: Chi tiết đơn có lối vào màn mẫu bày trí của đơn (bấm tên mẫu), kể cả khi mẫu đã ngưng.
- **FR-009**: Màn mẫu bày trí hiện tên mẫu, ảnh (bấm để phóng to, vuốt qua lại) và các bước hướng dẫn đánh số.
- **FR-010**: Tab Khác có mục **Gói và mẫu**: danh sách gói đang bán (tên, giá, theo thứ tự quản lý sắp; bấm vào xem hàng chuẩn) và danh sách mẫu đang dùng, có ô tìm theo tên không phân biệt dấu.

**Thông tin công ty**

- **FR-011**: Cài đặt trên trang quản lý có thêm ô số điện thoại công ty, kiểm tra định dạng số Việt Nam (10 số, bắt đầu bằng 0).
- **FR-012**: Tab Khác có mục **Công ty**: tên, địa chỉ (bấm mở chỉ đường), số điện thoại (bấm mở trình gọi).

**Thông báo công ty**

- **FR-013**: Trang quản lý có mục **Thông báo**: đăng (tiêu đề tối đa 120 ký tự, nội dung tối đa 2.000 ký tự, cả hai bắt buộc), sửa, gỡ (hỏi lại trước khi gỡ). Danh sách mới nhất ở trên, kèm ngày đăng và ngày sửa nếu có.
- **FR-014**: Đăng thông báo thì mọi nhân viên đang hoạt động nhận một thông báo đẩy: dòng đầu "Thông báo mới", dòng sau là tiêu đề thông báo. Sửa không gửi lại. Bấm thông báo đẩy mở thẳng thông báo đó trong app.
- **FR-015**: App có mục **Thông báo** trong tab Khác: danh sách thông báo còn hiệu lực, mới nhất ở trên, chưa đọc in đậm. Tab Khác và mục Thông báo hiện số chưa đọc.
- **FR-016**: Mở một thông báo thì thông báo đó thành đã đọc với nhân viên đó (theo tài khoản, không theo máy).
- **FR-017**: Thông báo đã sửa ghi "đã sửa" kèm ngày sửa; thông báo đã gỡ không còn hiện cho nhân viên.
- **FR-018**: Trang quản lý không hiện ai đã đọc thông báo (chủ dự án không cần); việc đã đọc chỉ dùng cho dấu chưa đọc của nhân viên.

**Chung**

- **FR-019**: Mọi màn mới của app xem được khi mất mạng bằng bản đã tải gần nhất, kèm dòng "Chưa có mạng · số liệu lúc HH:mm". Chưa có bản lưu thì báo "Chưa có mạng. Cần có mạng để xem lần đầu." Đăng xuất thì xóa bản lưu.
- **FR-020**: Chỉ nhân viên đã đăng nhập mới xem được gói, mẫu, công ty, thông báo trong app. Chỉ quản lý mới đăng, sửa, gỡ thông báo, sửa hàng chuẩn của gói, ảnh và hướng dẫn mẫu, số điện thoại công ty.
- **FR-021**: App nhân viên: màn 320 điểm, chữ phóng 1,5 lần, các màn mới không tràn chữ. Trang quản lý: các màn mới hoặc sửa không tràn ở cửa sổ 1280×800.
- **FR-022**: Dữ liệu mẫu (seed) và dữ liệu thử chỉ dùng tên, địa chỉ, số điện thoại và ảnh giả; không logo hay tên thật.

### Key Entities

- **Mẫu bày trí** (đã có): thêm ảnh tham khảo (thứ tự, ảnh) và các bước hướng dẫn (thứ tự, nội dung); bỏ danh sách hàng hóa.
- **Gói** (đã có): tên, giá, đang bán hay ngưng, thứ tự; thêm **hàng chuẩn** (tên, đơn vị, số lượng, ghi chú, thứ tự).
- **Hàng hóa của đơn** (đã có): danh sách món của đơn; thêm bản hàng chuẩn của gói tại lúc tạo đơn để so sánh thêm, bớt, đổi.
- **Thông tin công ty** (đã có): thêm số điện thoại.
- **Thông báo công ty** (mới): tiêu đề, nội dung, người đăng, ngày đăng, ngày sửa, đã gỡ hay chưa.
- **Lượt đọc thông báo** (mới): nhân viên nào đã đọc thông báo nào, lúc nào.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Nhân viên nhìn khung Hàng hóa của một đơn biết đúng món nào thêm, bớt, đổi so với gói chuẩn trong 100% đơn thử (gồm đơn đúng chuẩn, đơn có cả ba loại thay đổi, đơn tạo trước phase này).
- **SC-002**: Từ chi tiết đơn, nhân viên mở được mẫu bày trí của đơn trong 1 lần chạm và thấy ảnh đầu tiên trong 2 giây khi có mạng.
- **SC-003**: Khi mất mạng, 100% mẫu bày trí và thông báo đã xem trước đó vẫn mở được.
- **SC-004**: Sau khi quản lý bấm Đăng, máy nhân viên đang có mạng nhận thông báo đẩy trong 1 phút.
- **SC-005**: Số chưa đọc trong app khớp với số thông báo nhân viên chưa mở trong 100% trường hợp thử (kể cả đọc trên máy khác, thông báo bị gỡ).
- **SC-006**: Màn 320 điểm với chữ phóng 1,5 lần trên app nhân viên, và cửa sổ 1280×800 trên trang quản lý: không màn mới nào tràn chữ.

## Assumptions

- Quy mô theo master-plan: 1 quản lý, vài nhân viên. Thông báo gửi cho mọi nhân viên đang hoạt động, không chọn từng người.
- Thông báo không có hạn hết hiệu lực; quản lý tự gỡ khi không cần.
- Thông báo chỉ là chữ, không đính kèm ảnh hay file trong phase này.
- Ảnh mẫu bày trí do quản lý tải lên từ máy tính; app nhân viên chỉ xem.
- Dữ liệu hiện có là dữ liệu giả: danh sách hàng hóa trong mẫu bày trí được chuyển thành hàng chuẩn của gói khi cần cho dữ liệu mẫu, rồi bỏ khỏi mẫu; không cần giữ.
- Hạ tầng thông báo đẩy và lưu ảnh đã có từ các phase trước được dùng lại.
- Chỉ đường mở bằng Google Maps như các phase trước.
