# Feature Specification: Gói, bảng giá và nhận đơn trên trang quản lý

**Feature Branch**: `005-order-intake`

**Created**: 2026-11-07

**Status**: Đã duyệt

**Input**: Phase 2. Quản lý tạo đơn bằng nhập tay, dán tin nhắn, hoặc nhập file Excel theo mẫu đơn cũ (cột Khu vực là quận/huyện). Danh sách đơn lọc và sắp theo quận/huyện, ngày, trạng thái, sẵn chọn nhiều đơn cho Phase 3 chia đơn. Bảng giá mẫu do chủ dự án đưa. Đơn lưu giá lúc tạo. Bộ đọc tin nhắn dùng chung, sửa lỗi đọc giờ "2h chiều".

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Nhập đơn từ file Excel (Priority: P1)

Quản lý tải lên file Excel theo mẫu đơn cũ, xem trước từng dòng, sửa dòng lỗi rồi lưu tất cả vào danh sách đơn.

**Why this priority**: Đây là cách quản lý nhận nhiều đơn nhất mỗi ngày, tiết kiệm thời gian nhất.

**Independent Test**: Tải lên `specs/005-order-intake/don-hang-mau.xlsx`, lưu, thấy đủ 28 đơn trong danh sách với đúng quận/huyện, gói, giá, cọc, ngày, giờ.

**Acceptance Scenarios**:

1. **Given** file đúng mẫu, **When** tải lên, **Then** thấy bảng xem trước với từng đơn: khách, số điện thoại, quận/huyện, mẫu, gói, ngày, giờ, địa chỉ, giá, tiền cọc, ghi chú, và số dòng hợp lệ trên tổng số dòng.
2. **Given** một dòng thiếu ngày, thiếu địa chỉ hoặc giá không đọc được, **When** xem trước, **Then** dòng đó được đánh dấu lỗi kèm lý do, sửa được ngay trong bảng hoặc bỏ dòng đó.
3. **Given** một dòng trùng đơn đã có (cùng số điện thoại và cùng ngày), **When** xem trước, **Then** dòng đó được đánh dấu trùng và mặc định không lưu, quản lý vẫn chọn lưu được.
4. **Given** tên quận/huyện viết khác nhau như "Q.1", "Quận 1", "q1", **When** xem trước, **Then** đều được nhận là cùng một quận. Tên không nhận ra thì để "Chưa rõ" và sửa được.
5. **Given** đã xem trước, **When** bấm lưu, **Then** chỉ các dòng được chọn được lưu, thấy thông báo số đơn đã lưu, và các đơn xuất hiện trong danh sách.
6. **Given** file không đúng định dạng hoặc không có dòng nào, **When** tải lên, **Then** thấy lời báo rõ ràng, không lưu gì.

---

### User Story 2 - Danh sách đơn lọc theo quận/huyện (Priority: P1)

Quản lý xem toàn bộ đơn, lọc và sắp theo quận/huyện, ngày, trạng thái, chọn nhiều đơn cùng lúc.

**Why this priority**: Là nơi quản lý làm việc hằng ngày và là bước chuẩn bị cho chia đơn ở Phase 3.

**Independent Test**: Sau khi nhập file mẫu, lọc một quận và một ngày, số đơn khớp với file.

**Acceptance Scenarios**:

1. **Given** có đơn, **When** mở danh sách, **Then** thấy mã đơn, khách, quận/huyện, gói, ngày, giờ, giá, tiền cọc, trạng thái, sắp mặc định theo ngày rồi giờ.
2. **Given** đang xem danh sách, **When** chọn một hoặc nhiều quận/huyện, **Then** chỉ còn đơn của các quận đó và thấy số đơn theo từng quận.
3. **Given** đang xem danh sách, **When** chọn khoảng ngày hoặc trạng thái, **Then** danh sách lọc theo, các bộ lọc dùng cùng nhau được.
4. **Given** đang xem danh sách, **When** sắp theo quận/huyện, ngày hoặc giá, **Then** thứ tự đổi theo.
5. **Given** đang xem danh sách, **When** tìm theo tên khách, số điện thoại hoặc mã đơn, **Then** thấy đúng đơn.
6. **Given** đang xem danh sách, **When** chọn nhiều đơn, **Then** thấy số đơn đã chọn và tổng giá của chúng.
7. **Given** chưa có đơn hoặc bộ lọc không khớp, **When** xem danh sách, **Then** thấy trạng thái trống phù hợp.

---

### User Story 3 - Tạo đơn bằng tay hoặc dán tin nhắn (Priority: P2)

Quản lý tạo một đơn bằng cách dán tin nhắn xác nhận đơn hoặc nhập tay, chọn gói, mẫu và hàng hóa.

**Why this priority**: Dùng cho đơn lẻ ngoài file Excel.

**Independent Test**: Dán một tin nhắn mẫu, kiểm tra các trường được điền sẵn, lưu, thấy đơn trong danh sách.

**Acceptance Scenarios**:

1. **Given** đang tạo đơn, **When** dán tin nhắn đúng mẫu cũ, **Then** các trường được điền sẵn và vẫn sửa được trước khi lưu.
2. **Given** tin nhắn ghi giờ kiểu "2h chiều", "3h chiều", **When** đọc, **Then** ra 14:00, 15:00, không ra 2 giờ sáng.
3. **Given** đang tạo đơn, **When** chọn một gói, **Then** giá được điền theo bảng giá hiện hành và vẫn sửa được.
4. **Given** đang tạo đơn, **When** chọn một mẫu, **Then** bảng hàng hóa được điền theo mẫu đó. Đổi mẫu khác thì hỏi trước khi thay bảng hàng hóa đã sửa.
5. **Given** bảng hàng hóa, **When** thêm, sửa, xóa dòng, **Then** mỗi dòng có tên, đơn vị tính, số lượng, ghi chú.
6. **Given** thiếu trường bắt buộc, **When** lưu, **Then** thấy lỗi cạnh trường đó.
7. **Given** đơn chưa chia cho ai, **When** sửa hoặc hủy, **Then** lưu được. Hủy cần xác nhận, đơn đã hủy vẫn xem được.

---

### User Story 4 - Gói, mẫu và bảng giá (Priority: P2)

Quản lý xem và sửa danh sách gói với giá, danh sách mẫu với hàng hóa mặc định.

**Why this priority**: Cần cho tạo đơn và nhập Excel, nhưng ít khi đổi.

**Independent Test**: Đổi giá một gói, tạo đơn mới có giá mới, đơn cũ giữ giá cũ.

**Acceptance Scenarios**:

1. **Given** lần đầu chạy, **When** mở bảng giá, **Then** có sẵn 7 gói mẫu với giá mẫu.
2. **Given** bảng giá, **When** thêm, sửa tên hoặc giá, ngừng dùng một gói, **Then** lưu được. Gói ngừng dùng không hiện khi tạo đơn mới nhưng đơn cũ vẫn hiện đúng tên.
3. **Given** đã có đơn dùng một gói, **When** đổi giá gói đó, **Then** giá của đơn cũ không đổi.
4. **Given** danh sách mẫu, **When** thêm, sửa hàng hóa mặc định, **Then** đơn tạo sau dùng hàng hóa mới, đơn cũ giữ nguyên.

---

### User Story 5 - Phân quyền (Priority: P1)

Chỉ quản lý được xem và thay đổi đơn, gói, mẫu, bảng giá.

**Why this priority**: Bắt buộc theo bộ quy chuẩn.

**Independent Test**: Gọi các chức năng mới bằng tài khoản nhân viên, đều bị từ chối.

**Acceptance Scenarios**:

1. **Given** tài khoản nhân viên, **When** gọi bất kỳ chức năng đơn, gói, mẫu, bảng giá, **Then** bị từ chối.
2. **Given** chưa đăng nhập hoặc phiên hết hạn, **When** gọi các chức năng đó, **Then** bị từ chối.
3. **Given** quản lý còn mật khẩu tạm, **When** gọi các chức năng đó, **Then** bị từ chối như các chức năng khác.

### Edge Cases

- File quá lớn hoặc quá 500 dòng: báo lỗi, không đọc.
- Dòng trống ở giữa hoặc cuối file: bỏ qua.
- Hai dòng trong cùng file trùng nhau: dòng sau được đánh dấu trùng.
- Ngày cúng đã qua: cảnh báo nhưng vẫn cho lưu.
- Tiền cọc lớn hơn giá: báo lỗi dòng đó.
- Giá trong file khác giá gói hiện hành: giữ giá trong file và hiện chênh lệch.
- Gói hoặc mẫu trong file chưa có trong danh mục: giữ tên như file, đánh dấu để quản lý chọn lại hoặc giữ nguyên.
- Một ô có hai số điện thoại: giữ cả hai, số đầu là số chính.
- Giờ không đọc được: để trống và đánh dấu, không tự đoán.
- Nhập cùng một file hai lần: lần hai các dòng đều bị đánh dấu trùng.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Nhập file Excel theo đúng cột của mẫu đơn cũ: STT, Nhân viên, Khách hàng, Khu vực, Mẫu cúng, Ngày đặt, Ngày cúng, Giờ, Địa chỉ, SĐT, Ghi chú, Giá.
- **FR-002**: Có bước xem trước trước khi lưu: đánh dấu dòng lỗi, dòng trùng, dòng cảnh báo, sửa hoặc bỏ được từng dòng.
- **FR-003**: Đọc được giá dạng `1.990.000 đ`, `2450000đ`, `2,890,000`, `999.000đ`; giờ dạng `9h cúng`, `10h30`, `2h chiều`, `9:00`, `16h`; tiền cọc từ ghi chú như "đã cọc 500k", "cọc 200K"; tên gói từ ghi chú.
- **FR-004**: Quận/huyện chuẩn hóa theo danh sách quận/huyện cũ của TP.HCM, cộng thêm "Khác" và "Chưa rõ". Tên không nhận ra ra "Chưa rõ", "Khác" chỉ chọn tay.
- **FR-005**: Mỗi đơn có mã đơn tự sinh, không trùng.
- **FR-006**: Đơn lưu lại tên gói, giá, tên mẫu và bảng hàng hóa lúc tạo. Đổi bảng giá hoặc mẫu không làm đổi đơn đã có.
- **FR-007**: Danh sách đơn lọc theo quận/huyện, khoảng ngày, trạng thái, tìm theo khách, số điện thoại, mã đơn; sắp theo ngày giờ, quận/huyện, giá; chọn nhiều đơn và thấy tổng.
- **FR-008**: Tạo đơn bằng nhập tay hoặc dán tin nhắn; chọn gói, mẫu; sửa bảng hàng hóa.
- **FR-009**: Sửa và hủy đơn khi đơn chưa được chia. Không xóa hẳn đơn.
- **FR-010**: Quản lý gói (tên, giá, đang dùng hoặc ngừng) và mẫu (tên, hàng hóa mặc định).
- **FR-011**: Dữ liệu mẫu ban đầu có 7 gói: Gói 1 999.000đ, Gói 2 1.990.000đ, Gói Mụ cao cấp 2.450.000đ, Gói Đầy tháng cao cấp 3.290.000đ, Gói Thần tài 1.490.000đ, Gói Nhà mới 2.890.000đ, Gói Xe 790.000đ, cùng các mẫu xuất hiện trong file mẫu.
- **FR-012**: Bộ đọc tin nhắn và bảng Excel dùng chung một quy tắc đọc cho trang quản lý và app nhân viên.
- **FR-013**: Mọi chức năng mới chỉ dành cho quản lý; mặc định từ chối, có test cho từng vai trò.
- **FR-014**: Tiền lưu bằng số nguyên VND.
- **FR-015**: App nhân viên không đổi trong phase này.

### Key Entities

- **Gói**: tên, giá hiện hành, đang dùng hay ngừng.
- **Mẫu**: tên (ví dụ Đầy tháng bé gái), danh sách hàng hóa mặc định.
- **Hàng hóa của mẫu**: tên, đơn vị tính, số lượng, ghi chú.
- **Khách hàng**: tên, một hoặc nhiều số điện thoại.
- **Đơn**: mã đơn, khách, quận/huyện, địa chỉ, ngày, giờ, tên gói và giá lúc tạo, tên mẫu, bảng hàng hóa của đơn, tiền cọc, quà tặng, ghi chú, nguồn tạo (nhập tay, tin nhắn, Excel), trạng thái, người tạo.
- **Lượt nhập Excel**: tên file, thời điểm, người nhập, số dòng đọc, đã lưu, bỏ qua.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Nhập file mẫu 28 đơn, từ lúc chọn file tới lúc lưu xong dưới 1 phút.
- **SC-002**: Với file mẫu, 100% dòng đọc đúng quận/huyện, giá, ngày, giờ, tiền cọc so với file.
- **SC-003**: Lọc theo một quận và một ngày ra đúng số đơn, dưới 1 giây với 500 đơn.
- **SC-004**: Tạo một đơn bằng dán tin nhắn trong tối đa 3 thao tác sau khi dán.
- **SC-005**: Đổi giá gói không làm đổi giá của bất kỳ đơn nào đã tạo.
- **SC-006**: Tài khoản nhân viên bị từ chối ở 100% chức năng mới.
- **SC-007**: Chủ dự án duyệt giao diện các màn mới bằng mắt.

## Assumptions

- Chia đơn cho nhân viên, thông báo đẩy và app nhân viên nhận đơn từ máy chủ thuộc Phase 3. Phase 2 chỉ chuẩn bị chọn nhiều đơn.
- Tiền công giao hàng vẫn tính trên app như hiện tại, chuyển lên máy chủ ở Phase 6.
- Bảng giá chỉ giữ giá hiện hành, chưa cần lịch sử giá, vì đơn đã lưu giá lúc tạo.
- Lọc theo quận/huyện cũ của TP.HCM, vì địa chỉ khách và cách chia tuyến vẫn quen theo quận cũ. Phường mới có thể thêm sau.
- Cột Nhân viên trong file được đọc và lưu làm thông tin tham khảo, không dùng để chia đơn ở phase này.
- Dữ liệu đều là dữ liệu giả, file mẫu nằm trong `specs/005-order-intake/don-hang-mau.xlsx`.
- Giao diện trang quản lý theo hướng gốm men lam chủ dự án duyệt qua bản mẫu: xanh lam chủ đạo, nền men ngà, khung chỉ lam đôi, con dấu trạng thái, hình mâm cúng, ngày âm lịch cạnh ngày cúng, thanh đơn đang chọn màu vàng thếp. App nhân viên và màn đăng nhập không đổi.
