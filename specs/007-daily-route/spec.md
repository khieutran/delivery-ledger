# Feature Specification: Tuyến giao trong ngày và chỉ đường từng chặng

**Feature Branch**: `007-daily-route`

**Created**: 2026-11-09

**Status**: Draft

**Input**: Phase 4. Tuyến giao trong ngày và chỉ đường từng chặng, miễn phí, không dùng dịch vụ bản đồ trả phí. Quản lý nhập tên, địa chỉ công ty và ngưỡng cảnh báo sát giờ (mặc định 60 phút) trong mục Cài đặt mới. Nhân viên xem tuyến trong ngày xếp theo giờ cúng, kéo để đổi thứ tự rồi Chốt tuyến; quản lý thấy tuyến đã chốt. Mỗi đơn có nút Chỉ đường mở Google Maps điền sẵn điểm đi và điểm đến: chặng đầu từ công ty tới đơn đầu, chặng sau từ đơn trước tới đơn sau. Có nút xem cả tuyến (chia nhiều phần khi quá số điểm Maps nhận). Hai đơn liền nhau cách nhau dưới ngưỡng thì cảnh báo Sát giờ và gợi ý Từ chối. Chia lại, hủy, đổi giờ cập nhật tuyến.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Nhân viên đi từng chặng không phải tự tìm địa chỉ (Priority: P1)

Trước đây nhân viên tự xem đơn, tự gõ từng địa chỉ vào bản đồ và tự nghĩ thứ tự đi. Giờ app xếp sẵn các đơn trong ngày thành tuyến; ở mỗi đơn chỉ cần bấm Chỉ đường là bản đồ mở với điểm đi và điểm đến đã điền: đơn đầu đi từ công ty, các đơn sau đi từ đơn ngay trước.

**Why this priority**: Đây là việc nhân viên làm nhiều lần mỗi ngày ngoài đường, tiết kiệm thời gian và tránh gõ sai địa chỉ.

**Independent Test**: Có công ty ở "Quận 1" và ba đơn trong ngày lúc 9:00, 10:30, 14:00. Mở tuyến ngày đó, bấm Chỉ đường ở từng đơn: bản đồ mở lần lượt Công ty → Đơn 1, Đơn 1 → Đơn 2, Đơn 2 → Đơn 3.

**Acceptance Scenarios**:

1. **Given** nhân viên có các đơn được chia trong một ngày, **When** mở mục Theo ngày của ngày đó, **Then** thấy tuyến: các đơn đánh số 1, 2, 3… theo giờ cúng, giữa hai đơn có dòng chặng ghi "Từ <điểm trước>".
2. **Given** tuyến có đơn đầu, **When** bấm Chỉ đường ở đơn đầu, **Then** bản đồ mở với điểm đi là địa chỉ công ty, điểm đến là địa chỉ đơn đó.
3. **Given** đơn thứ hai trở đi, **When** bấm Chỉ đường, **Then** bản đồ mở với điểm đi là địa chỉ đơn ngay trước trong tuyến, điểm đến là đơn đang chọn.
4. **Given** quản lý chưa nhập địa chỉ công ty, **When** bấm Chỉ đường ở đơn đầu, **Then** bản đồ mở với điểm đi là vị trí hiện tại của điện thoại và app nhắc một lần rằng chưa có địa chỉ công ty.
5. **Given** tuyến có nhiều đơn, **When** bấm Xem cả tuyến, **Then** bản đồ mở với công ty và tất cả đơn theo đúng thứ tự; tuyến dài hơn số điểm bản đồ nhận được thì app chia thành Phần 1, Phần 2… nối tiếp nhau.
6. **Given** đơn không có giờ cúng, **When** xếp tuyến, **Then** đơn đó đứng cuối tuyến và có ghi "Chưa có giờ".
7. **Given** máy không có app bản đồ, **When** bấm Chỉ đường, **Then** chỉ đường mở trên trình duyệt.

---

### User Story 2 - Nhân viên đổi thứ tự và chốt tuyến (Priority: P1)

Thứ tự mặc định theo giờ cúng; khi hai đơn cùng giờ hoặc nhân viên muốn đi khác, nhân viên kéo để đổi thứ tự rồi bấm Chốt tuyến. Các chặng tính lại theo thứ tự mới; quản lý thấy tuyến đã chốt.

**Why this priority**: Giờ cúng chỉ là gợi ý; người đi đường biết rõ đường nào thuận. Chốt tuyến cho quản lý biết nhân viên sẽ đi thế nào.

**Independent Test**: Tuyến ba đơn, kéo đơn 3 lên vị trí 2, bấm Chốt tuyến; chặng của đơn được kéo đổi điểm đi; trang quản lý thấy đúng thứ tự mới và giờ chốt.

**Acceptance Scenarios**:

1. **Given** tuyến chưa chốt, **When** kéo một đơn sang vị trí khác, **Then** số thứ tự và các chặng cập nhật ngay, nút Chốt tuyến sáng lên.
2. **Given** đã đổi thứ tự, **When** bấm Chốt tuyến, **Then** tuyến được lưu với nhãn "Đã chốt lúc HH:mm", mở lại app vẫn giữ thứ tự đó.
3. **Given** tuyến đã chốt, **When** nhân viên đổi thứ tự lần nữa, **Then** nhãn đổi thành "Chưa chốt lại" cho tới khi bấm Chốt tuyến.
4. **Given** đang mất mạng, **When** bấm Chốt tuyến, **Then** app báo cần có mạng để chốt và giữ nguyên thứ tự đang xếp trên máy.
5. **Given** tuyến đã chốt, **When** quản lý chia thêm đơn cùng ngày, hủy hoặc chia lại một đơn trong tuyến, **Then** đơn mới chen vào theo giờ cúng, đơn bị lấy đi biến khỏi tuyến, tuyến chuyển sang "Cần chốt lại" kèm lý do.
6. **Given** quản lý đổi giờ một đơn trong tuyến đã chốt, **When** nhân viên mở tuyến, **Then** đơn giữ vị trí đã chốt, tuyến chuyển sang "Cần chốt lại" và cảnh báo sát giờ tính theo giờ mới.

---

### User Story 3 - Cảnh báo hai đơn quá sát giờ (Priority: P2)

Giữa hai đơn liền nhau trong tuyến, nếu giờ cúng cách nhau ít hơn ngưỡng quản lý đặt (mặc định 60 phút) hoặc đơn sau có giờ sớm hơn đơn trước, app hiện cảnh báo đỏ và gợi ý Từ chối đơn sau.

**Why this priority**: Giúp nhân viên thấy sớm đơn không kịp để trả về quản lý từ hôm trước, thay vì trễ giờ cúng hôm sau.

**Independent Test**: Hai đơn 9:00 và 9:40 liền nhau với ngưỡng 60 phút: giữa hai đơn có cảnh báo "Sát giờ: cách 40 phút" và nút Từ chối ở đơn 9:40.

**Acceptance Scenarios**:

1. **Given** hai đơn liền nhau cách nhau dưới ngưỡng, **When** xem tuyến, **Then** dòng chặng giữa hai đơn có cảnh báo đỏ "Sát giờ: cách N phút" kèm chữ, không chỉ màu.
2. **Given** đơn sau có giờ sớm hơn đơn trước do nhân viên kéo đổi, **When** xem tuyến, **Then** có cảnh báo "Sai thứ tự giờ".
3. **Given** cảnh báo sát giờ, **When** bấm Từ chối ngay trên cảnh báo, **Then** mở luồng từ chối đơn của Phase 3 với lý do gợi ý sẵn "Sát giờ đơn <mã>", nhân viên sửa được trước khi gửi.
4. **Given** quản lý đổi ngưỡng thành 90 phút, **When** nhân viên tải lại tuyến, **Then** cảnh báo tính theo ngưỡng mới.
5. **Given** đơn không có giờ cúng, **When** xét cảnh báo, **Then** không tính cảnh báo cho chặng có đơn đó.

---

### User Story 4 - Quản lý cài đặt công ty và xem tuyến của nhân viên (Priority: P2)

Quản lý nhập tên và địa chỉ công ty cùng ngưỡng cảnh báo trong mục Cài đặt mới; xem được tuyến từng nhân viên trong một ngày, đã chốt hay chưa.

**Why this priority**: Địa chỉ công ty là điểm đầu mọi tuyến; quản lý cần biết nhân viên sẽ đi thế nào để sắp xếp và gọi hỏi khi cần.

**Independent Test**: Nhập địa chỉ công ty, lưu; mở tuyến của một nhân viên ngày mai trên trang quản lý, thấy thứ tự đơn, trạng thái chốt và các cảnh báo sát giờ giống trên app.

**Acceptance Scenarios**:

1. **Given** mục Cài đặt, **When** quản lý nhập tên, địa chỉ công ty và ngưỡng rồi lưu, **Then** giá trị được lưu và app nhân viên dùng ở lần tải tuyến kế tiếp.
2. **Given** ngưỡng ngoài khoảng 15–240 phút hoặc địa chỉ trống, **When** lưu, **Then** báo lỗi cạnh trường và không lưu.
3. **Given** trang quản lý, **When** chọn một nhân viên và một ngày, **Then** thấy tuyến: thứ tự đơn, giờ cúng, quận/huyện, trạng thái liên hệ, trạng thái tuyến (Chưa chốt, Đã chốt lúc…, Cần chốt lại) và cảnh báo sát giờ.
4. **Given** tài khoản nhân viên, **When** mở hoặc sửa cài đặt công ty, xem tuyến của nhân viên khác, **Then** bị từ chối.

---

### Edge Cases

- Ngày chỉ có một đơn: tuyến một chặng Công ty → Đơn 1, không có cảnh báo.
- Hai đơn cùng địa chỉ (ví dụ hai mâm cùng nhà): chặng giữa hai đơn ghi "Cùng địa chỉ", không cần chỉ đường.
- Địa chỉ đơn thiếu hoặc quá ngắn: Chỉ đường vẫn mở với chuỗi địa chỉ kèm quận/huyện; nhân viên tự chỉnh trên bản đồ.
- Đơn bị từ chối hoặc chuyển cho người khác sau khi chốt: biến khỏi tuyến, chặng của đơn kế tiếp đổi điểm đi sang đơn đứng trước.
- Nhân viên mở tuyến lúc mất mạng: hiện tuyến lần tải trước kèm giờ cập nhật; Chỉ đường vẫn mở được vì chỉ cần địa chỉ.
- Quản lý đổi địa chỉ công ty khi đã có tuyến chốt: chặng đầu dùng địa chỉ mới, không cần chốt lại.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Trang quản lý có mục Cài đặt cho quản lý nhập tên công ty, địa chỉ công ty (3–300 ký tự) và ngưỡng cảnh báo sát giờ (15–240 phút, mặc định 60). Chỉ quản lý đọc và sửa toàn bộ cài đặt; nhân viên chỉ nhận địa chỉ công ty và ngưỡng kèm tuyến của mình.
- **FR-002**: Tuyến là danh sách đơn Đã chia hoặc Đã liên hệ của một nhân viên trong một ngày, theo thứ tự. Mặc định xếp theo giờ cúng tăng dần, đơn không có giờ đứng cuối, cùng giờ thì theo mã đơn.
- **FR-003**: Mục Theo ngày của app nhân viên hiển thị tuyến của ngày đang xem: số thứ tự, thẻ đơn theo bộ thiết kế đã duyệt, dòng chặng giữa hai đơn ghi điểm đi.
- **FR-004**: Nút Chỉ đường ở mỗi đơn mở ứng dụng bản đồ trên máy với điểm đi và điểm đến điền sẵn: đơn đầu đi từ địa chỉ công ty, đơn sau đi từ đơn ngay trước theo thứ tự tuyến hiện tại. Không gọi dịch vụ bản đồ trả phí nào.
- **FR-005**: Nút Xem cả tuyến mở bản đồ với công ty và các đơn theo thứ tự; vượt số điểm bản đồ nhận một lần thì chia thành nhiều phần nối tiếp, mỗi phần bắt đầu từ điểm cuối của phần trước.
- **FR-006**: Nhân viên kéo để đổi thứ tự đơn trong tuyến; bấm Chốt tuyến lưu thứ tự lên máy chủ kèm thời điểm chốt. Chốt cần có mạng.
- **FR-007**: Tuyến có ba trạng thái: Chưa chốt, Đã chốt (kèm giờ), Cần chốt lại. Tuyến đã chốt chuyển sang Cần chốt lại khi có đơn được thêm, bị lấy đi, hủy, đổi giờ hoặc khi nhân viên đổi thứ tự sau khi chốt; kèm lý do ngắn.
- **FR-008**: Đơn mới vào tuyến đã chốt chen theo giờ cúng; đơn rời tuyến thì các đơn còn lại giữ thứ tự tương đối.
- **FR-009**: Giữa hai đơn liền nhau có cảnh báo Sát giờ khi giờ cúng cách nhau dưới ngưỡng, và cảnh báo Sai thứ tự giờ khi đơn sau sớm hơn đơn trước. Không cảnh báo khi một trong hai đơn không có giờ. Cảnh báo luôn có chữ.
- **FR-010**: Từ cảnh báo, nhân viên mở được luồng từ chối của Phase 3 cho đơn sau với lý do gợi ý sẵn, sửa được trước khi gửi.
- **FR-011**: Trang quản lý xem được tuyến của một nhân viên trong một ngày với thứ tự, trạng thái tuyến và cảnh báo giống app.
- **FR-012**: Nhân viên chỉ đọc và chốt tuyến của chính mình; chỉ quản lý đọc tuyến của mọi nhân viên và sửa cài đặt.
- **FR-013**: App giữ bản sao tuyến đã tải để xem khi mất mạng, kèm giờ cập nhật.
- **FR-014**: Giao diện mới theo bộ thiết kế đã duyệt của từng ứng dụng; vùng bấm tối thiểu 44 điểm, không tràn ở màn 320 điểm và chữ 1,5 lần; kéo đổi thứ tự có cách thay thế không cần kéo (nút lên, xuống) cho người dùng trình đọc màn hình.

### Key Entities

- **Cài đặt công ty**: tên, địa chỉ, ngưỡng cảnh báo sát giờ, người sửa và thời điểm sửa gần nhất.
- **Tuyến**: thuộc một nhân viên và một ngày; danh sách đơn theo thứ tự; trạng thái (Chưa chốt, Đã chốt, Cần chốt lại), thời điểm chốt, lý do cần chốt lại.
- **Chặng**: suy ra từ tuyến, gồm điểm đi (công ty hoặc đơn trước) và điểm đến (đơn hiện tại), khoảng cách giờ cúng giữa hai đầu; không lưu riêng.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Từ màn tuyến, nhân viên mở chỉ đường cho một chặng trong 1 thao tác, không phải gõ địa chỉ.
- **SC-002**: Với mọi tuyến đã kiểm thử, điểm đi của chặng đầu là địa chỉ công ty và điểm đi của mỗi chặng sau là địa chỉ đơn đứng ngay trước.
- **SC-003**: Nhân viên đổi thứ tự và chốt một tuyến 5 đơn trong dưới 1 phút.
- **SC-004**: Mọi cặp đơn liền nhau cách nhau dưới ngưỡng đều có cảnh báo, không có cảnh báo sai với cặp cách nhau từ ngưỡng trở lên.
- **SC-005**: Sau khi quản lý chia thêm, chia lại, hủy hoặc đổi giờ một đơn, tuyến của nhân viên phản ánh đúng ở lần tải kế tiếp và mang trạng thái Cần chốt lại nếu đã chốt.
- **SC-006**: Hệ thống không phát sinh chi phí dịch vụ bản đồ.

## Assumptions

- Chủ dự án chốt ngày 2026-11-09: chỉ đường từng chặng bằng cách mở ứng dụng bản đồ với địa chỉ điền sẵn, miễn phí; không tính quãng đường hay thời gian di chuyển trong hệ thống ở phase này. Địa chỉ công ty nhập ở mục Cài đặt; thứ tự mặc định theo giờ cúng, cho kéo đổi rồi chốt; cảnh báo sát giờ mặc định 60 phút.
- Cảnh báo sát giờ chỉ dựa trên khoảng cách giờ cúng, không dựa trên quãng đường thật. Khi cần tính đường thật (dịch vụ bản đồ trả phí) sẽ thêm ở phase sau mà không đổi luồng.
- Một tuyến cho mỗi nhân viên mỗi ngày; chưa có nhiều chuyến trong ngày.
- Google Maps nhận tối đa khoảng 10 điểm một lần mở (điểm đi, các điểm dừng, điểm đến); số chính xác ghi ở plan.
- Bước Xuất phát, Tới nơi, km và cảnh báo trễ theo thời gian thực thuộc Phase 5; Phase 4 không thu vị trí của nhân viên (ngoài việc ứng dụng bản đồ tự dùng vị trí khi chưa có địa chỉ công ty).
- Một quản lý; thông tin công ty là dữ liệu cấu hình, không nằm trong code.
- Mọi dữ liệu dùng trong phát triển và test là dữ liệu giả.
