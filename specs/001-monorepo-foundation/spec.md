# Feature Specification: Phase 0 - Nền tảng hệ thống

**Feature Branch**: `001-monorepo-foundation`

**Created**: 2026-11-06

**Status**: Draft

**Input**: User description: "Phase 0 - Nền tảng của hệ thống Sổ Giao Hàng: tổ chức lại repo gồm app nhân viên, web quản lý, phần dùng chung và backend chạy được trên VM tự quản lý; nâng công cụ phát triển; có cơ sở dữ liệu với dữ liệu giả cho 1 quản lý và 1 nhân viên; có kiểm tra tự động; hai ứng dụng kết nối được tới backend. Chưa có đăng nhập hay tính năng nghiệp vụ."

## User Scenarios & Testing *(mandatory)*

Người dùng của phase này là chủ dự án, với vai trò người phát triển và vận hành. Quản lý và nhân viên chưa dùng tới phase này.

### User Story 1 - Khởi động backend bằng một lệnh (Priority: P1)

Chủ dự án chạy một lệnh và có ngay backend cùng cơ sở dữ liệu đang hoạt động, đã có sẵn dữ liệu giả, trên máy cá nhân. Cách chạy này cũng dùng được trên VM sau này.

**Why this priority**: Mọi phase sau đều cần backend. Không có phần này thì không làm được gì tiếp.

**Independent Test**: Trên máy chưa có dữ liệu, chạy lệnh khởi động rồi hỏi địa chỉ kiểm tra sức khỏe; backend báo hoạt động và xác nhận cơ sở dữ liệu kết nối được.

**Acceptance Scenarios**:

1. **Given** máy chưa có dữ liệu, **When** chủ dự án chạy lệnh khởi động, **Then** backend và cơ sở dữ liệu chạy lên, cấu trúc dữ liệu được tạo tự động.
2. **Given** backend đang chạy, **When** gọi địa chỉ kiểm tra sức khỏe, **Then** nhận trạng thái hoạt động, phiên bản và tình trạng cơ sở dữ liệu.
3. **Given** cơ sở dữ liệu đang tắt, **When** gọi địa chỉ kiểm tra sức khỏe, **Then** backend báo không khỏe và nói rõ cơ sở dữ liệu không kết nối được.
4. **Given** đã có dữ liệu, **When** tắt rồi khởi động lại, **Then** dữ liệu vẫn còn nguyên.

---

### User Story 2 - Có dữ liệu giả để làm việc (Priority: P1)

Chủ dự án chạy một lệnh để nạp dữ liệu giả gồm 1 quản lý và 1 nhân viên giao, và có thể xóa đi nạp lại bất cứ lúc nào.

**Why this priority**: Dự án chỉ dùng dữ liệu giả, và Phase 1 cần sẵn hai vai trò này.

**Independent Test**: Chạy lệnh nạp dữ liệu hai lần liên tiếp, rồi xác nhận có đúng 1 quản lý và 1 nhân viên, không bị trùng.

**Acceptance Scenarios**:

1. **Given** cơ sở dữ liệu trống, **When** chạy lệnh nạp dữ liệu giả, **Then** có đúng 1 người vai trò quản lý và 1 người vai trò nhân viên giao.
2. **Given** dữ liệu giả đã có, **When** chạy lại lệnh nạp, **Then** không sinh bản ghi trùng.
3. **Given** cấu trúc dữ liệu có thay đổi mới, **When** khởi động lại backend, **Then** thay đổi được áp dụng mà dữ liệu cũ không mất.

---

### User Story 3 - Hai ứng dụng kết nối được backend (Priority: P2)

Chủ dự án mở app nhân viên và trang quản lý, thấy mỗi bên báo đã kết nối được tới backend. Khi backend tắt, cả hai báo rõ là mất kết nối.

**Why this priority**: Chứng minh cả hệ thống nối thông từ đầu đến cuối trước khi xây tính năng.

**Independent Test**: Bật backend, mở từng ứng dụng và xem trạng thái kết nối; tắt backend rồi xem trạng thái đổi.

**Acceptance Scenarios**:

1. **Given** backend đang chạy, **When** mở trang quản lý, **Then** thấy trạng thái đã kết nối cùng phiên bản backend.
2. **Given** backend đang chạy, **When** mở màn hình kiểm tra kết nối trong app nhân viên, **Then** thấy trạng thái đã kết nối cùng phiên bản backend.
3. **Given** backend đang tắt, **When** mở một trong hai ứng dụng, **Then** thấy thông báo mất kết nối bằng tiếng Việt, ứng dụng không bị treo, và có nút thử lại.
4. **Given** chạy trên máy ảo hoặc điện thoại thật, **When** đổi địa chỉ backend bằng cấu hình, **Then** không phải sửa code.

---

### User Story 4 - Repo được tổ chức lại mà app hiện tại không hỏng (Priority: P2)

Repo có các phần riêng cho app nhân viên, trang quản lý, phần dùng chung và backend. App hiện tại vẫn chạy và toàn bộ test cũ vẫn pass trên công cụ phát triển mới.

**Why this priority**: Là nền cho hai ứng dụng dùng chung logic, và không được làm mất phần đã chạy đúng.

**Independent Test**: Chạy toàn bộ test cũ và build app Android sau khi đổi cấu trúc.

**Acceptance Scenarios**:

1. **Given** repo sau khi tổ chức lại, **When** chạy test của app nhân viên, **Then** toàn bộ test cũ đều pass.
2. **Given** repo sau khi tổ chức lại, **When** build app nhân viên cho Android, **Then** build thành công và app mở được.
3. **Given** một đoạn logic trong phần dùng chung, **When** cả hai ứng dụng dùng đoạn đó, **Then** không phải sao chép code.

---

### User Story 5 - Kiểm tra tự động trước khi gộp code (Priority: P3)

Chủ dự án chạy một lệnh để kiểm tra toàn bộ repo. Quy trình tương tự tự chạy khi đẩy code lên kho từ xa.

**Why this priority**: Giữ cổng chất lượng trong bộ quy chuẩn, nhưng các phần khác vẫn làm được trước.

**Independent Test**: Cố tình làm một test fail, chạy lệnh kiểm tra và xác nhận lệnh báo lỗi đúng phần bị hỏng.

**Acceptance Scenarios**:

1. **Given** code không có lỗi, **When** chạy lệnh kiểm tra, **Then** kiểm tra tĩnh và test của mọi phần đều chạy và lệnh báo thành công.
2. **Given** có một test fail, **When** chạy lệnh kiểm tra, **Then** lệnh báo thất bại và chỉ ra phần bị lỗi.

### Edge Cases

- Cổng mạng cần dùng đang bị chiếm: lệnh khởi động báo lỗi rõ thay vì treo.
- Thiếu file cấu hình môi trường: backend từ chối khởi động và nói rõ thiếu mục nào.
- Backend trả lời quá chậm: ứng dụng dừng chờ sau thời gian giới hạn và báo mất kết nối.
- Ứng dụng và backend khác phiên bản: màn hình kết nối vẫn hiện được phiên bản backend để nhận biết.
- Migration lỗi giữa chừng: backend không chạy với cấu trúc dữ liệu dở dang.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Repo MUST có các phần tách biệt cho app nhân viên, trang quản lý, logic dùng chung và backend.
- **FR-002**: Backend và cơ sở dữ liệu MUST khởi động được bằng một lệnh, cùng một cách trên máy cá nhân và trên VM.
- **FR-003**: Backend MUST có địa chỉ kiểm tra sức khỏe, trả về trạng thái, phiên bản và tình trạng cơ sở dữ liệu, không cần đăng nhập và không lộ thông tin nhạy cảm.
- **FR-004**: Thay đổi cấu trúc dữ liệu MUST được quản lý bằng migration lưu trong git và tự áp dụng khi khởi động.
- **FR-005**: Dữ liệu MUST được giữ lại sau khi khởi động lại.
- **FR-006**: Hệ thống MUST có cấu trúc dữ liệu lõi cho người dùng và vai trò, gồm hai vai trò quản lý và nhân viên giao.
- **FR-007**: Hệ thống MUST có lệnh nạp dữ liệu giả, chạy lặp lại không tạo trùng, và chỉ dùng thông tin giả.
- **FR-008**: Lệnh nạp dữ liệu giả MUST từ chối chạy trên môi trường được đánh dấu là production.
- **FR-009**: Trang quản lý và app nhân viên MUST hiện trạng thái kết nối backend, gồm phiên bản khi kết nối được và thông báo tiếng Việt kèm nút thử lại khi mất kết nối.
- **FR-010**: Địa chỉ backend của hai ứng dụng MUST đổi được bằng cấu hình lúc build hoặc lúc chạy, không sửa code.
- **FR-011**: Bí mật và cấu hình theo môi trường MUST không nằm trong git; repo có file mẫu liệt kê đủ các mục cần điền.
- **FR-012**: Công cụ phát triển Flutter MUST được nâng lên bản ổn định mới, và các test hiện có MUST vẫn pass.
- **FR-013**: App nhân viên hiện tại MUST được chuyển vào cấu trúc mới và giữ nguyên hành vi.
- **FR-014**: Repo MUST có một lệnh chạy kiểm tra tĩnh và test cho mọi phần, và cấu hình để quy trình tương tự tự chạy trên kho từ xa.
- **FR-015**: Repo MUST có hướng dẫn cài đặt và chạy từ đầu.
- **FR-016**: Phase này MUST NOT có đăng nhập hay tính năng nghiệp vụ mới.

### Key Entities

- **Người dùng**: một người trong hệ thống, có họ tên, số điện thoại, trạng thái hoạt động, và một vai trò. Chưa có mật khẩu ở phase này.
- **Vai trò**: quản lý hoặc nhân viên giao.
- **Trạng thái hệ thống**: kết quả kiểm tra sức khỏe, gồm tình trạng chung, phiên bản và tình trạng cơ sở dữ liệu. Không lưu trữ.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Từ một bản repo mới và các công cụ đã cài, làm theo hướng dẫn có backend chạy cùng dữ liệu giả trong dưới 10 phút.
- **SC-002**: Sau khi backend sẵn sàng, cả hai ứng dụng hiện trạng thái đã kết nối trong vòng 3 giây kể từ lúc mở.
- **SC-003**: Khi backend tắt, cả hai ứng dụng hiện thông báo mất kết nối trong vòng 10 giây và không bị treo.
- **SC-004**: 100% test của app hiện tại pass sau khi tổ chức lại repo và nâng công cụ.
- **SC-005**: Chạy lệnh nạp dữ liệu giả 3 lần liên tiếp vẫn có đúng 2 người dùng.
- **SC-006**: Lệnh kiểm tra toàn repo phát hiện được 100% trường hợp có test fail ở bất kỳ phần nào, và hoàn tất trong dưới 10 phút.
- **SC-007**: Không có bí mật hay dữ liệu thật nào trong git, kiểm chứng bằng quét repo.

## Assumptions

- Cách làm backend đã chốt ở `docs/master-plan.md`: thư mục riêng, sau này chạy trên VM do chủ dự án tự quản lý. Phase này chỉ cần chạy được trên máy cá nhân, việc đưa lên VM thuộc Phase 10.
- Quy mô là 1 quản lý và 1 nhân viên, dữ liệu đều là giả, nên không đặt yêu cầu tải cao.
- App hiện tại được giữ nguyên chức năng và thêm màn hình kiểm tra kết nối, thay vì làm app trống, để không mất phần đang chạy. Các phase sau mới thay dần theo luồng mới.
- Repo hiện chưa có kho từ xa, nên lệnh kiểm tra chạy trên máy là bắt buộc, còn cấu hình tự chạy trên kho từ xa chỉ có tác dụng khi chủ dự án đẩy code lên.
- Dữ liệu trong bộ nhớ cục bộ của app hiện tại không được chuyển lên backend.
- Docker, Node và Flutter được phép cài sẵn trên máy phát triển.
- Phase này chỉ kiểm chứng Android và web. iOS chưa được build lại vì máy chưa có Xcode, nên có thể phát sinh lỗi iOS sau khi nâng Flutter; quyết định lại trước Phase 5.
