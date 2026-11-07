# Feature Specification: Làm mới các màn app nhân viên

**Feature Branch**: `004-courier-screens`

**Created**: 2026-11-07

**Status**: Đã duyệt

**Input**: Đợt 2 của làm mới giao diện app nhân viên: danh sách đơn, chi tiết đơn, thêm đơn, thanh tab, thu nhập, hồ sơ. Lấy ý tưởng từ thiết kế của chủ dự án, làm đẹp và đúng chuẩn, không giữ y chang. Chưa có backend đơn hàng, dùng dữ liệu hiện có. Không đồng bộ sang trang quản lý.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Xem và điều phối đơn trong ngày (Priority: P1)

Nhân viên mở app, nhìn một lần là biết hôm nay có bao nhiêu đơn, đơn nào đang ở trạng thái nào, và bắt đầu hoặc kết thúc ca giao.

**Why this priority**: Đây là màn nhân viên nhìn nhiều nhất, quyết định cảm nhận về cả app.

**Independent Test**: Có đơn ở ba trạng thái trong cùng một ngày, mở tab Giao Hàng, kiểm tra thẻ đơn, số đếm, bắt đầu và kết thúc ca.

**Acceptance Scenarios**:

1. **Given** có đơn trong ngày, **When** mở tab Giao Hàng, **Then** thấy số đơn đã giao, đang giao, ngày đang xem và các thẻ đơn gồm khách, gói, địa chỉ, giờ có mặt, trạng thái.
2. **Given** các đơn ở trạng thái khác nhau, **When** xem danh sách, **Then** mỗi trạng thái có màu riêng kèm chữ, người không phân biệt được màu vẫn đọc được.
3. **Given** còn đơn chờ giao, **When** bấm bắt đầu và xác nhận, **Then** các đơn chờ chuyển sang đang giao.
4. **Given** còn đơn đang giao chưa nhập km, **When** bấm kết thúc, **Then** app giải thích còn bao nhiêu đơn và cách hoàn thành.
5. **Given** ngày không có đơn, **When** mở tab, **Then** thấy trạng thái trống có lối thêm đơn.
6. **Given** tải đơn lỗi, **When** mở tab, **Then** thấy lời báo lỗi và cách thử lại, không phải màn trắng.

---

### User Story 2 - Xử lý một đơn tới khi hoàn thành (Priority: P1)

Nhân viên mở một đơn, xem đủ thông tin, gọi khách, nhập km và tiền tip, thấy tổng tiền rồi hoàn thành đơn.

**Why this priority**: Đây là việc sinh ra thu nhập, sai số tiền là lỗi nặng nhất.

**Independent Test**: Mở một đơn đang giao, nhập km và tip, hoàn thành, kiểm tra số tiền ở màn thu nhập.

**Acceptance Scenarios**:

1. **Given** đơn đang giao, **When** mở chi tiết, **Then** thấy khách, số điện thoại, địa chỉ, loại, gói, giờ, giờ có mặt, ghi chú nổi bật, trạng thái, ba ô ảnh Trước, Giữa, Sau.
2. **Given** đang xem chi tiết, **When** bấm số điện thoại, **Then** mở trình gọi điện với đúng số.
3. **Given** đơn chưa hoàn thành, **When** nhập km và tip, **Then** tiền đơn, tiền km và tổng cập nhật ngay, đúng quy tắc tính tiền hiện có.
4. **Given** chưa nhập km, **When** bấm hoàn thành, **Then** app báo lỗi ngay cạnh ô km và không lưu.
5. **Given** đã nhập đủ, **When** xác nhận hoàn thành, **Then** đơn chuyển sang đã giao và quay về danh sách.
6. **Given** đơn đã giao, **When** mở chi tiết, **Then** thông tin chỉ đọc, hiện đúng số đã lưu.
7. **Given** đơn chưa giao, **When** chọn sửa đơn, **Then** sửa được thông tin và trạng thái như hiện có.

---

### User Story 3 - Thêm đơn bằng cách dán tin nhắn hoặc nhập tay (Priority: P2)

Nhân viên dán tin nhắn xác nhận đơn, xem lại phần đã đọc được rồi lưu. Không dán được thì nhập tay.

**Why this priority**: Thêm đơn dùng ít hơn xem đơn, nhưng hiện có hai đường đi trùng nhau gây rối.

**Independent Test**: Dán một tin nhắn mẫu, lưu, thấy đơn trong danh sách. Nhập tay một đơn khác, lưu, thấy đơn trong danh sách.

**Acceptance Scenarios**:

1. **Given** đang ở danh sách đơn, **When** bấm thêm đơn, **Then** mở một màn thêm đơn duy nhất có hai cách là dán văn bản và nhập tay.
2. **Given** đã dán văn bản đúng mẫu, **When** phân tích, **Then** thấy báo thành công và bản xem trước gồm khách, liên hệ, ngày, giờ, địa chỉ, gói, ghi chú, giá, tiền cọc.
3. **Given** văn bản không đọc được, **When** phân tích, **Then** thấy lời báo cạnh ô nhập, nội dung đã dán vẫn còn.
4. **Given** bản xem trước đúng, **When** lưu, **Then** đơn xuất hiện trong danh sách của ngày đó.
5. **Given** nhập tay thiếu trường bắt buộc, **When** lưu, **Then** thấy lỗi ngay cạnh trường đó.
6. **Given** đang nhập dở, **When** bấm hủy hoặc phím Back, **Then** app hỏi trước khi bỏ nội dung.

---

### User Story 4 - Xem thu nhập (Priority: P2)

Nhân viên xem tổng thu nhập tháng, chọn một ngày trên lịch để xem từng đơn trong ngày.

**Why this priority**: Là lý do nhân viên ghi đơn, nhưng xem ít lần hơn trong ngày.

**Independent Test**: Hoàn thành hai đơn, mở tab Thu Nhập, kiểm tra tổng tháng và chi tiết ngày.

**Acceptance Scenarios**:

1. **Given** có đơn đã giao, **When** mở tab Thu Nhập, **Then** thấy số ngày làm, số đơn, phí đơn, phí km, tiền tip và tổng tháng.
2. **Given** đang xem tháng, **When** đổi tháng hoặc năm, **Then** số liệu và lịch cập nhật theo.
3. **Given** ngày có đơn, **When** chọn ngày đó, **Then** thấy từng đơn và tổng ngày.
4. **Given** ngày không có đơn, **When** chọn ngày đó, **Then** thấy lời báo không có đơn.

---

### User Story 5 - Tab Khác và hồ sơ (Priority: P3)

Nhân viên vào tab Khác để xem hồ sơ, đổi mật khẩu, kiểm tra kết nối và đăng xuất.

**Why this priority**: Dùng ít, nhưng phải cùng một giao diện với phần còn lại.

**Independent Test**: Mở tab Khác, đi vào từng mục, đăng xuất.

**Acceptance Scenarios**:

1. **Given** đã đăng nhập, **When** chuyển giữa ba tab Giao Hàng, Thu Nhập, Khác, **Then** tab đang chọn rõ ràng và mỗi tab giữ vị trí cuộn.
2. **Given** đang ở tab Khác, **When** bấm hồ sơ, đổi mật khẩu hoặc kiểm tra kết nối, **Then** mở đúng màn với cùng giao diện.
3. **Given** đang ở tab Khác, **When** đăng xuất, **Then** về màn mở đầu.

### Edge Cases

- Tên khách, địa chỉ hoặc ghi chú rất dài: thẻ đơn cắt gọn, chi tiết hiện đủ.
- Đơn đã hủy: hiện trong danh sách với nhãn riêng, không bấm bắt đầu được.
- Màn 320 điểm và chữ phóng to 1,5 lần: không tràn, nút vẫn bấm được.
- Bàn phím mở ở màn chi tiết và thêm đơn: ô đang nhập và nút lưu không bị che.
- Km nhập số thập phân bằng dấu phẩy hoặc dấu chấm: tính đúng như hiện có.
- Số tiền lớn: không tràn dòng, định dạng VND.
- Hệ thống tắt hoạt ảnh: chuyển màn không có hiệu ứng, chức năng đủ.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Các màn dùng chung một bộ màu, chữ, khoảng cách và kiểu thẻ, cùng họ với màn mở đầu đã duyệt.
- **FR-002**: Giữ nguyên mọi quy tắc tính tiền và dữ liệu đã lưu trên máy. Đơn cũ vẫn mở được sau khi cập nhật.
- **FR-003**: Mọi hành động hiện có của danh sách, chi tiết, thêm đơn, sửa đơn và thu nhập vẫn làm được, trừ một thay đổi chủ dự án đã duyệt: đơn đã giao hoặc đã hủy không sửa được nữa.
- **FR-004**: Mỗi màn có đủ trạng thái đang tải, trống và lỗi.
- **FR-005**: Trạng thái đơn luôn có chữ đi kèm màu, độ tương phản chữ đạt tối thiểu 4,5:1.
- **FR-006**: Vùng bấm tối thiểu 44 điểm, nút chỉ có biểu tượng phải có nhãn cho trình đọc màn hình.
- **FR-007**: Lỗi nhập hiện ngay cạnh trường bị lỗi.
- **FR-008**: Chỉ còn một đường thêm đơn. Tab thứ ba đổi thành Khác.
- **FR-009**: Không tràn ở màn 320 điểm và chữ phóng to 1,5 lần.
- **FR-010**: Trang quản lý không đổi giao diện.
- **FR-011**: Mã của các màn được làm lại nằm đúng chuẩn cấu trúc, không còn file quá 500 dòng trong phần đã làm lại.

### Key Entities

- **Đơn**: khách, liên hệ, ngày, giờ, địa chỉ, gói, ghi chú, giá, tiền cọc, trạng thái.
- **Lượt giao**: km, tiền đơn, tiền km, tip, tổng, thứ tự trong ngày.
- **Thu nhập tháng**: tổng hợp từ các lượt giao theo ngày.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Từ danh sách, nhân viên mở chi tiết và bấm gọi khách trong tối đa 2 lần chạm.
- **SC-002**: Sau khi dán tin nhắn, nhân viên lưu được đơn trong tối đa 2 lần chạm.
- **SC-003**: Với cùng dữ liệu đầu vào, số tiền của mọi đơn giống hệt trước khi làm lại.
- **SC-004**: Toàn bộ luồng thêm đơn, bắt đầu, hoàn thành, xem thu nhập chạy được trên máy ảo mà không lỗi.
- **SC-005**: Không có màn nào tràn ở 320 điểm với chữ 1,5 lần.
- **SC-006**: Chủ dự án duyệt giao diện bằng mắt.

## Assumptions

- Đơn vẫn lưu trên máy như hiện tại. Nối backend là việc của Phase 2 trở đi.
- Lấy ý tưởng từ thiết kế của chủ dự án: thẻ theo màu trạng thái, ghi chú đỏ, giá xanh lá, cọc cam, nút bắt đầu xanh, kết thúc đỏ. Không giữ y chang.
- Ba ô ảnh hiện chỉ đánh dấu đã chụp, chưa chụp thật. Đợt này giữ nguyên hành vi đó, chụp ảnh thật thuộc Phase 5.
- Bảng hàng hóa, Thay Mẫu Cúng Khác và lựa chọn Đơn Sắp, Đơn Giao trong thiết kế chưa có dữ liệu và logic, nên để lại cho Phase 2 và Phase 6.
- Hồ sơ và đổi mật khẩu dùng chung với trang quản lý, nên chỉ đổi qua giao diện chung của app nhân viên.
