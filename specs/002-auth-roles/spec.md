# Feature Specification: Phase 1 - Đăng nhập, vai trò và hồ sơ nhân viên

**Feature Branch**: `002-auth-roles`

**Created**: 2026-11-07

**Status**: Draft

**Input**: User description: "Phase 1 - Đăng nhập, vai trò và hồ sơ nhân viên: quản lý tạo và quản lý tài khoản nhân viên trên trang quản lý, nhân viên và quản lý đăng nhập vào đúng ứng dụng của mình, phân quyền đúng theo vai trò ở backend, mặc định từ chối. Dùng dữ liệu giả, quy mô 1 quản lý và 1 nhân viên, không có tính năng nghiệp vụ đơn hàng."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Đăng nhập vào đúng ứng dụng (Priority: P1)

Quản lý đăng nhập vào trang quản lý, nhân viên giao đăng nhập vào app, bằng số điện thoại và mật khẩu. Sau khi đăng nhập, họ ở lại phiên làm việc cho tới khi đăng xuất hoặc phiên hết hạn.

**Why this priority**: Mọi tính năng sau đều cần biết ai đang dùng hệ thống.

**Independent Test**: Dùng tài khoản giả đăng nhập vào từng ứng dụng, đóng mở lại ứng dụng, rồi đăng xuất.

**Acceptance Scenarios**:

1. **Given** tài khoản quản lý đang hoạt động, **When** đăng nhập đúng trên trang quản lý, **Then** vào được trang chủ và thấy tên mình.
2. **Given** tài khoản nhân viên đang hoạt động, **When** đăng nhập đúng trên app, **Then** vào được màn hình làm việc.
3. **Given** chưa đăng nhập, **When** mở một trong hai ứng dụng, **Then** chỉ thấy màn hình đăng nhập.
4. **Given** sai số điện thoại hoặc mật khẩu, **When** đăng nhập, **Then** thấy một thông báo chung bằng tiếng Việt, không cho biết phần nào sai.
5. **Given** đang đăng nhập, **When** đóng rồi mở lại ứng dụng trong thời hạn phiên, **Then** không phải đăng nhập lại.
6. **Given** đang đăng nhập, **When** đăng xuất, **Then** về màn hình đăng nhập và phiên đó không còn dùng được, kể cả khi có người giữ lại thông tin phiên.
7. **Given** tài khoản nhân viên, **When** đăng nhập trang quản lý, **Then** bị từ chối và được báo tài khoản không dùng được ở ứng dụng này. Tài khoản quản lý đăng nhập app nhân viên cũng tương tự.

---

### User Story 2 - Phân quyền theo vai trò (Priority: P1)

Backend mặc định từ chối mọi yêu cầu, chỉ cho phép khi đúng người và đúng vai trò, dù ai đó tự gọi thẳng tới backend không qua ứng dụng.

**Why this priority**: Là nguyên tắc IV của bộ quy chuẩn, và mọi phase sau dựa vào đây để bảo vệ dữ liệu tiền và đơn hàng.

**Independent Test**: Gọi thẳng từng chức năng với ba trường hợp: chưa đăng nhập, nhân viên, quản lý, rồi đối chiếu bảng quyền.

**Acceptance Scenarios**:

1. **Given** chưa đăng nhập, **When** gọi bất kỳ chức năng nào ngoài đăng nhập và kiểm tra sức khỏe, **Then** bị từ chối.
2. **Given** đăng nhập là nhân viên, **When** gọi chức năng của quản lý, **Then** bị từ chối và không lộ dữ liệu.
3. **Given** đăng nhập là nhân viên, **When** xem hoặc sửa hồ sơ của người khác, **Then** bị từ chối.
4. **Given** một chức năng mới được thêm mà quên khai báo quyền, **When** gọi chức năng đó, **Then** bị từ chối.
5. **Given** thông tin phiên giả, hỏng hoặc đã hết hạn, **When** gọi bất kỳ chức năng nào, **Then** bị từ chối.

---

### User Story 3 - Quản lý tài khoản nhân viên (Priority: P2)

Quản lý xem danh sách nhân viên, tạo tài khoản mới, sửa thông tin, khóa hoặc mở khóa tài khoản và đặt lại mật khẩu trên trang quản lý.

**Why this priority**: Không có đăng ký tự do, nên đây là cách duy nhất có tài khoản mới.

**Independent Test**: Quản lý tạo một nhân viên giả, nhân viên đó đăng nhập, quản lý khóa tài khoản, xác nhận nhân viên bị đẩy ra.

**Acceptance Scenarios**:

1. **Given** quản lý trên trang danh sách, **When** tạo nhân viên với họ tên và số điện thoại hợp lệ, **Then** tài khoản được tạo và quản lý nhận mật khẩu tạm một lần.
2. **Given** số điện thoại đã có người dùng, **When** tạo tài khoản, **Then** bị từ chối với thông báo rõ.
3. **Given** nhân viên đang đăng nhập, **When** quản lý khóa tài khoản, **Then** yêu cầu tiếp theo của nhân viên bị từ chối, app quay về màn hình đăng nhập, và không đăng nhập lại được.
4. **Given** tài khoản đã khóa, **When** quản lý mở khóa, **Then** nhân viên đăng nhập lại được.
5. **Given** nhân viên quên mật khẩu, **When** quản lý đặt lại mật khẩu, **Then** có mật khẩu tạm mới và mọi phiên cũ của nhân viên hết hiệu lực.
6. **Given** quản lý đang đăng nhập, **When** tự khóa tài khoản của mình, **Then** bị từ chối để hệ thống luôn còn một quản lý.

---

### User Story 4 - Hồ sơ và đổi mật khẩu (Priority: P2)

Mỗi người xem được hồ sơ của mình và đổi mật khẩu. Ai dùng mật khẩu tạm phải đổi mật khẩu trước khi làm việc khác.

**Why this priority**: Quản lý không nên biết mật khẩu lâu dài của nhân viên.

**Independent Test**: Đăng nhập bằng mật khẩu tạm, xác nhận bị buộc đổi, đổi xong đăng nhập lại bằng mật khẩu mới.

**Acceptance Scenarios**:

1. **Given** đăng nhập bằng mật khẩu tạm, **When** vào ứng dụng, **Then** chỉ có thể đổi mật khẩu, mọi chức năng khác bị từ chối cho tới khi đổi xong.
2. **Given** đã đăng nhập, **When** mở hồ sơ, **Then** thấy họ tên, số điện thoại và vai trò của mình.
3. **Given** đang đổi mật khẩu, **When** nhập sai mật khẩu hiện tại, **Then** bị từ chối.
4. **Given** đang đổi mật khẩu, **When** mật khẩu mới không đạt yêu cầu, **Then** thấy lý do bằng tiếng Việt.
5. **Given** đổi mật khẩu thành công, **When** có phiên khác của tài khoản đó, **Then** các phiên khác hết hiệu lực.

### Edge Cases

- Nhập sai mật khẩu nhiều lần: tài khoản bị tạm khóa đăng nhập, kể cả khi lần sau nhập đúng, và thông báo không tiết lộ tài khoản có tồn tại hay không.
- Phiên hết hạn đang lúc dùng: ứng dụng về màn hình đăng nhập với lời giải thích, không treo.
- Mất mạng khi đăng nhập: báo lỗi kết nối, phân biệt với sai mật khẩu.
- Mất mạng khi đã đăng nhập: không tự đăng xuất; app vẫn mở được các màn hình cục bộ hiện có.
- Hai quản lý cùng sửa một nhân viên: bản lưu sau thắng ở phase này, vì chỉ có một quản lý.
- Đổi số điện thoại sang số đã có người dùng: bị từ chối.
- Số điện thoại nhập có dấu cách hoặc dấu gạch: được chuẩn hóa trước khi so sánh.

## Requirements *(mandatory)*

### Functional Requirements

**Đăng nhập và phiên**

- **FR-001**: Người dùng MUST đăng nhập bằng số điện thoại và mật khẩu. Không có đăng ký tự do.
- **FR-002**: Trang quản lý MUST chỉ nhận vai trò quản lý; app nhân viên MUST chỉ nhận vai trò nhân viên giao.
- **FR-003**: Thông báo đăng nhập sai MUST giống nhau cho sai số điện thoại, sai mật khẩu và tài khoản không tồn tại.
- **FR-004**: Sau 5 lần sai liên tiếp, đăng nhập của tài khoản MUST bị tạm khóa 15 phút.
- **FR-005**: Phiên MUST có thời hạn và duy trì được khi đóng mở ứng dụng: 12 giờ không hoạt động trên trang quản lý, 30 ngày không hoạt động trên app nhân viên.
- **FR-006**: Đăng xuất MUST làm phiên hết hiệu lực ở backend, không chỉ xóa trên máy.
- **FR-007**: Khóa tài khoản, đặt lại mật khẩu và đổi mật khẩu MUST làm các phiên liên quan hết hiệu lực ngay, trừ phiên vừa đổi mật khẩu.
- **FR-008**: Mật khẩu MUST NOT được lưu hoặc ghi log ở dạng đọc được. Thông tin phiên trên máy MUST nằm trong vùng lưu trữ an toàn của nền tảng khi nền tảng có hỗ trợ.

**Phân quyền**

- **FR-009**: Mọi chức năng của backend MUST mặc định yêu cầu đăng nhập; chỉ đăng nhập và kiểm tra sức khỏe được công khai một cách tường minh.
- **FR-010**: Quyền theo vai trò MUST được kiểm tra ở backend cho từng chức năng, theo bảng sau:

| Chức năng | Chưa đăng nhập | Nhân viên giao | Quản lý |
|---|---|---|---|
| Kiểm tra sức khỏe, đăng nhập | Có | Có | Có |
| Đăng xuất, xem hồ sơ mình, đổi mật khẩu mình | Không | Có | Có |
| Xem danh sách, tạo, sửa, khóa, mở khóa, đặt lại mật khẩu nhân viên | Không | Không | Có |

- **FR-011**: Khi còn mật khẩu tạm, mọi chức năng MUST bị từ chối trừ đổi mật khẩu, đăng xuất và xem hồ sơ mình.
- **FR-012**: Lỗi phân quyền MUST không làm lộ dữ liệu của tài nguyên bị từ chối.

**Quản lý tài khoản**

- **FR-013**: Quản lý MUST xem được danh sách nhân viên gồm họ tên, số điện thoại, trạng thái.
- **FR-014**: Quản lý MUST tạo được nhân viên; hệ thống sinh mật khẩu tạm và chỉ hiện một lần.
- **FR-015**: Quản lý MUST sửa được họ tên và số điện thoại của nhân viên. Số điện thoại MUST đúng 10 chữ số và không trùng.
- **FR-016**: Quản lý MUST khóa và mở khóa được nhân viên. Tài khoản bị khóa được giữ lại, không bị xóa.
- **FR-017**: Quản lý MUST đặt lại được mật khẩu nhân viên.
- **FR-018**: Quản lý MUST NOT khóa được chính mình hoặc đổi vai trò của mình. Phase này không có chức năng đổi vai trò.

**Hồ sơ và mật khẩu**

- **FR-019**: Người dùng MUST xem được hồ sơ của mình trên ứng dụng của mình.
- **FR-020**: Người dùng MUST đổi được mật khẩu bằng cách nhập mật khẩu hiện tại.
- **FR-021**: Mật khẩu mới MUST có ít nhất 8 ký tự, khác mật khẩu hiện tại và khác số điện thoại.

**Dữ liệu giả và phạm vi**

- **FR-022**: Lệnh nạp dữ liệu giả MUST cho 2 tài khoản giả đăng nhập được với mật khẩu mẫu ghi trong tài liệu, và vẫn bị chặn ở production.
- **FR-023**: App nhân viên MUST yêu cầu đăng nhập trước khi vào các màn hình hiện có. Màn hình giao hàng, thu nhập, thêm đơn và dữ liệu cục bộ giữ nguyên hành vi.
- **FR-024**: Mọi lần đăng nhập thành công, thất bại, khóa, mở khóa và đặt lại mật khẩu MUST được ghi lại với thời điểm và người liên quan, không kèm mật khẩu.
- **FR-025**: Phase này MUST NOT có tính năng đơn hàng hay chuyển dữ liệu cục bộ của app lên backend.

### Key Entities

- **Người dùng**: thêm thông tin đăng nhập, cờ đang dùng mật khẩu tạm, số lần đăng nhập sai và thời điểm hết tạm khóa.
- **Phiên đăng nhập**: thuộc một người dùng và một loại ứng dụng, có thời điểm hoạt động cuối, thời hạn và trạng thái thu hồi.
- **Nhật ký bảo mật**: sự kiện, thời điểm, người thực hiện và người bị tác động.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Người dùng đăng nhập xong trong dưới 30 giây kể từ lúc mở màn hình đăng nhập.
- **SC-002**: 100% ô trong bảng quyền ở FR-010 có test tự động cho cả ba trường hợp, và đều đúng.
- **SC-003**: Một chức năng thử chưa khai báo quyền bị từ chối, được kiểm chứng bằng test tự động.
- **SC-004**: Sau khi quản lý khóa tài khoản, yêu cầu tiếp theo của nhân viên bị từ chối ngay, và app về màn hình đăng nhập trong vòng 5 giây kể từ yêu cầu đó.
- **SC-005**: Không tìm thấy mật khẩu dạng đọc được trong cơ sở dữ liệu, log hay nhật ký sau khi chạy toàn bộ kịch bản kiểm chứng.
- **SC-006**: Tạo một nhân viên mới tới lúc nhân viên đó vào được app mất dưới 3 phút.
- **SC-007**: 100% test đã có của app và backend vẫn pass, và `quickstart` Phase 0 vẫn đạt.

## Assumptions

- Quy mô 1 quản lý, 1 nhân viên, dữ liệu giả, sản phẩm tự phát triển, theo `docs/master-plan.md`.
- Đăng nhập bằng số điện thoại và mật khẩu, không dùng mã SMS, để không phát sinh chi phí và dịch vụ ngoài.
- Không có chức năng tự khôi phục mật khẩu; quên mật khẩu thì nhờ quản lý đặt lại. Quản lý quên mật khẩu thì dùng lệnh quản trị trên máy chủ.
- Quản lý nhận mật khẩu tạm trên màn hình và tự chuyển cho nhân viên, hệ thống không gửi tin nhắn.
- Số liệu thời hạn phiên, số lần sai và thời gian tạm khóa là mặc định hợp lý, chỉnh được sau.
- Mã iOS chưa được kiểm chứng ở phase này, giống Phase 0.
- Backend chạy HTTP khi phát triển; HTTPS thuộc Phase 10 và bắt buộc trước khi mở ra Internet.
