# Feature Specification: Chia đơn và nhân viên nhận đơn

**Feature Branch**: `006-order-assignment`

**Created**: 2026-11-08

**Status**: Draft

**Input**: Phase 3. Quản lý chọn nhiều đơn từ danh sách đã lọc (theo quận/huyện, ngày) rồi chia cho một nhân viên; chia lại hoặc bỏ chia được trước khi nhân viên xuất phát. Nhân viên nhận thông báo đẩy khi có đơn mới được chia, bị lấy lại hoặc bị hủy. App nhân viên lấy đơn được chia từ máy chủ thay cho dữ liệu cục bộ, vẫn xem được khi mất mạng. Nhân viên xem chi tiết đơn, bấm gọi khách, ghi đã gọi được hoặc chưa gọi được kèm ghi chú. Trạng thái đơn thêm Đã chia và Đã liên hệ. Quản lý thấy đơn đã chia cho ai và trạng thái liên hệ trên danh sách đơn.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Quản lý chia đơn cho nhân viên (Priority: P1)

Quản lý lọc danh sách đơn theo quận/huyện và ngày, chọn các đơn cùng khu vực rồi chia cho một nhân viên trong một lần bấm. Sau đó danh sách cho biết đơn nào đã chia, chia cho ai.

**Why this priority**: Đây là việc mở đầu cả luồng giao hàng. Chưa chia được thì nhân viên không có gì để làm.

**Independent Test**: Lọc Thủ Đức ngày 12/11, chọn hết, chia cho một nhân viên, kiểm tra từng đơn hiện tên nhân viên và trạng thái Đã chia.

**Acceptance Scenarios**:

1. **Given** đã chọn nhiều đơn Mới, **When** bấm Chia cho nhân viên và chọn một người, **Then** các đơn chuyển sang Đã chia, hiện tên người nhận, thanh đơn đang chọn biến mất.
2. **Given** đang chọn người nhận, **When** xem danh sách nhân viên, **Then** chỉ thấy nhân viên đang hoạt động, mỗi người kèm số đơn đã có trong các ngày của những đơn đang chọn.
3. **Given** trong các đơn đang chọn có đơn đã hủy, **When** chia, **Then** hệ thống chia các đơn còn lại, báo rõ bao nhiêu đơn bị bỏ qua và vì sao.
4. **Given** đơn đã chia cho người A, **When** chia lại cho người B, **Then** đơn thuộc về B, A không còn thấy đơn, lịch sử ghi lại lần chia lại.
5. **Given** đơn đã chia, **When** quản lý bấm Bỏ chia, **Then** đơn về lại Mới, không thuộc về ai.
6. **Given** danh sách đơn, **When** lọc theo trạng thái hoặc theo nhân viên, **Then** chỉ còn đơn đúng điều kiện.

---

### User Story 2 - Nhân viên nhận đơn trên app (Priority: P1)

Nhân viên đăng nhập app và thấy đúng các đơn được chia cho mình, lấy từ máy chủ. Khi có đơn mới được chia, bị lấy lại hoặc bị hủy, điện thoại báo ngay kể cả khi không mở app.

**Why this priority**: Chia đơn mà nhân viên không biết thì vô ích. Đây là nửa còn lại của luồng chia đơn.

**Independent Test**: Quản lý chia hai đơn cho nhân viên, điện thoại nhân viên nhận một thông báo; mở app thấy đúng hai đơn. Quản lý bỏ chia một đơn, điện thoại báo và đơn biến khỏi app.

**Acceptance Scenarios**:

1. **Given** nhân viên đã đăng nhập, **When** mở app, **Then** chỉ thấy các đơn đang được chia cho mình, theo ngày, mới nhất từ máy chủ.
2. **Given** app đang đóng, **When** quản lý chia đơn cho nhân viên đó, **Then** điện thoại hiện thông báo kèm số đơn và ngày; bấm vào thông báo mở đúng danh sách ngày đó.
3. **Given** quản lý chia một lần nhiều đơn, **When** thông báo tới, **Then** chỉ có một thông báo gộp, không phải mỗi đơn một thông báo.
4. **Given** đơn đang thuộc nhân viên, **When** quản lý lấy lại, chia cho người khác hoặc hủy đơn, **Then** nhân viên nhận thông báo nói rõ đơn nào và lý do (bị lấy lại hoặc bị hủy), đơn biến khỏi danh sách.
5. **Given** quản lý đổi ngày, giờ hoặc địa chỉ của đơn đã chia, **When** thay đổi được lưu, **Then** nhân viên nhận thông báo đơn đã đổi thông tin và app hiện thông tin mới.
6. **Given** điện thoại mất mạng, **When** mở app, **Then** vẫn xem được các đơn đã tải lần trước, kèm dòng báo đang xem dữ liệu lúc mấy giờ.
7. **Given** nhân viên từ chối quyền thông báo, **When** dùng app, **Then** app vẫn tải đơn khi mở và khi kéo để làm mới, và nhắc một lần rằng sẽ không nhận được thông báo.

---

### User Story 3 - Nhân viên gọi khách và ghi kết quả liên hệ (Priority: P1)

Nhân viên mở một đơn, xem đủ thông tin để chuẩn bị, bấm gọi khách rồi ghi lại đã gọi được hay chưa gọi được, kèm ghi chú nếu cần.

**Why this priority**: Liên hệ khách trước ngày cúng là bước bắt buộc để chốt giờ và địa chỉ. Quản lý cần biết đơn nào đã liên hệ.

**Independent Test**: Mở một đơn Đã chia, gọi khách, ghi Đã gọi được với ghi chú; kiểm tra đơn chuyển sang Đã liên hệ trên app và trên trang quản lý.

**Acceptance Scenarios**:

1. **Given** đơn đã chia, **When** mở chi tiết, **Then** thấy khách, các số điện thoại, địa chỉ, quận/huyện, ngày dương và ngày âm, giờ, gói, hàng hóa kèm số lượng, tiền cọc, ghi chú, trạng thái.
2. **Given** đơn có nhiều số điện thoại, **When** bấm Gọi khách, **Then** chọn được số để gọi và mở trình gọi điện với đúng số đó.
3. **Given** vừa gọi xong, **When** chọn Đã gọi được và lưu, **Then** đơn chuyển sang Đã liên hệ, ghi chú (nếu có) đi kèm.
4. **Given** khách không nghe máy, **When** chọn Chưa gọi được và lưu, **Then** đơn vẫn Đã chia, lần thử được ghi lại kèm giờ, số lần thử tăng lên.
5. **Given** đơn đã liên hệ, **When** khách đổi ý cần gọi lại, **Then** nhân viên ghi thêm lần liên hệ mới; trạng thái giữ Đã liên hệ.
6. **Given** đang mất mạng, **When** ghi kết quả liên hệ, **Then** app lưu trên máy, hiện rõ chưa đồng bộ, tự gửi khi có mạng và không tạo bản ghi trùng.
7. **Given** đơn vừa bị lấy lại hoặc hủy trong lúc nhân viên đang mất mạng, **When** có mạng và gửi kết quả liên hệ, **Then** máy chủ từ chối, app báo đơn không còn thuộc về mình và bỏ bản ghi chờ gửi.

---

### User Story 4 - Quản lý theo dõi liên hệ (Priority: P2)

Quản lý nhìn danh sách đơn là biết đơn nào chưa chia, đã chia cho ai, đã liên hệ chưa, và mở một đơn để xem các lần liên hệ.

**Why this priority**: Giúp quản lý phát hiện đơn sắp tới ngày mà chưa ai gọi khách. Không chặn luồng chính nên đứng sau.

**Independent Test**: Có đơn ở các trạng thái Mới, Đã chia (chưa gọi được 2 lần), Đã liên hệ; kiểm tra cột trạng thái, tên nhân viên và lịch sử liên hệ trên trang quản lý.

**Acceptance Scenarios**:

1. **Given** danh sách đơn, **When** xem cột trạng thái, **Then** mỗi trạng thái Mới, Đã chia, Đã liên hệ, Đã hủy có dấu riêng kèm chữ; đơn đã chia hiện tên nhân viên.
2. **Given** đơn đã chia có lần chưa gọi được, **When** xem danh sách, **Then** thấy số lần chưa gọi được ngay ở dòng đơn.
3. **Given** mở một đơn, **When** xem chi tiết, **Then** thấy lịch sử: ai chia, chia cho ai, lúc nào; từng lần liên hệ với kết quả, giờ và ghi chú.

---

### User Story 5 - Phân quyền đơn được chia (Priority: P1)

Nhân viên chỉ xem và ghi được đơn được chia cho chính mình. Chỉ quản lý được chia, chia lại và bỏ chia.

**Why this priority**: Đơn có số điện thoại và địa chỉ khách thật. Lộ đơn của người khác là lỗi nghiêm trọng.

**Independent Test**: Gọi các thao tác chia đơn bằng tài khoản nhân viên, đọc và ghi đơn của người khác; mọi yêu cầu đều bị từ chối.

**Acceptance Scenarios**:

1. **Given** tài khoản nhân viên, **When** gọi thao tác chia, chia lại hoặc bỏ chia, **Then** bị từ chối.
2. **Given** tài khoản nhân viên A, **When** đọc hoặc ghi liên hệ cho đơn của B hoặc đơn chưa chia, **Then** bị từ chối như thể đơn không tồn tại.
3. **Given** nhân viên bị khóa, **When** quản lý chia đơn, **Then** không chọn được người đó; đơn đang thuộc người bị khóa vẫn hiện để quản lý chia lại.

---

### User Story 6 - Nhân viên từ chối đơn không nhận được (Priority: P1)

Quản lý thường chia đơn trước một ngày. Khi gọi khách hoặc xem lịch, nhân viên thấy đơn trùng hoặc quá sát giờ với đơn khác thì bấm Từ chối, gõ lý do. Đơn quay về quản lý để chia cho người khác.

**Why this priority**: Không có đường trả đơn thì nhân viên phải nhắn riêng cho quản lý, dễ sót và trễ giờ cúng.

**Independent Test**: Nhân viên từ chối một đơn đã chia với lý do "Trùng giờ đơn chị Lan"; đơn biến khỏi app, trên trang quản lý đơn về Mới có dấu "Bị trả về" kèm lý do và tên người trả; quản lý chia lại cho người khác được.

**Acceptance Scenarios**:

1. **Given** đơn Đã chia hoặc Đã liên hệ, **When** nhân viên bấm Từ chối, **Then** app hỏi lý do và chỉ cho gửi khi đã gõ lý do.
2. **Given** đã gõ lý do và xác nhận, **When** gửi xong, **Then** đơn biến khỏi danh sách của nhân viên, trên trang quản lý đơn về Mới, không thuộc ai, có dấu "Bị trả về" cùng lý do, người trả và giờ trả.
3. **Given** danh sách đơn của quản lý, **When** lọc "Bị trả về", **Then** chỉ còn các đơn bị trả về chưa được chia lại.
4. **Given** đơn bị trả về, **When** quản lý chia lại cho người khác, **Then** dấu "Bị trả về" mất đi, lịch sử vẫn giữ lần trả về.
5. **Given** đang mất mạng, **When** nhân viên từ chối, **Then** app báo cần có mạng để trả đơn và không đổi gì; đơn vẫn nằm trong danh sách.
6. **Given** quản lý vừa chia đơn đó cho người khác hoặc hủy, **When** nhân viên gửi từ chối, **Then** máy chủ báo đơn không còn của mình, app bỏ đơn khỏi danh sách.

---

### Edge Cases

- Nhân viên từ chối đơn cuối cùng của một ngày: số đếm và danh sách cập nhật ngay, không cần tải lại tay.

- Hai quản lý cùng chia một đơn gần như cùng lúc: lần lưu sau thắng, cả hai đều thấy kết quả cuối cùng sau khi tải lại, nhân viên bị lấy đơn nhận thông báo.
- Chia một đơn cho đúng người đang giữ: không đổi gì, không gửi thông báo.
- Chia đơn có ngày cúng đã qua: vẫn cho chia, hộp chọn người hiện cảnh báo.
- Nhân viên đăng nhập trên máy mới: nhận thông báo trên máy mới; máy cũ đã đăng xuất không nhận nữa.
- Gửi thông báo thất bại (máy tắt lâu, mất đăng ký): việc chia vẫn thành công; nhân viên thấy đơn ở lần mở app tiếp theo.
- Đơn bị hủy sau khi đã liên hệ: nhân viên vẫn nhận thông báo hủy.
- Mất mạng lâu rồi mở app: hiện dữ liệu cũ kèm giờ cập nhật, không xóa dữ liệu chỉ vì chưa tải được.
- Đăng xuất: dữ liệu đơn trên máy bị xóa để người sau dùng máy không thấy đơn của người trước.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Quản lý chia một hoặc nhiều đơn cho một nhân viên đang hoạt động trong một thao tác, từ các đơn đang chọn trên danh sách đã lọc.
- **FR-002**: Chỉ chia được đơn Mới, Đã chia hoặc Đã liên hệ. Đơn đã hủy bị bỏ qua và được báo lại với quản lý.
- **FR-003**: Quản lý chia lại cho người khác hoặc bỏ chia được ở mọi đơn Đã chia hoặc Đã liên hệ. Bỏ chia đưa đơn về Mới. Chia lại đưa đơn về Đã chia vì người mới chưa liên hệ khách.
- **FR-004**: Hộp chọn người nhận chỉ liệt kê nhân viên đang hoạt động, mỗi người kèm số đơn đang giữ trong các ngày của những đơn đang chọn.
- **FR-005**: Mọi lần chia, chia lại, bỏ chia, hủy và ghi liên hệ được lưu thành lịch sử của đơn: ai làm, lúc nào, từ ai sang ai, kết quả và ghi chú.
- **FR-006**: Danh sách đơn của quản lý có thêm trạng thái Đã chia và Đã liên hệ, cột người nhận, số lần chưa gọi được, bộ lọc theo nhân viên và lựa chọn "Chưa chia".
- **FR-007**: App nhân viên lấy danh sách đơn được chia từ máy chủ, theo ngày. Đơn không còn thuộc về nhân viên phải biến khỏi app ở lần đồng bộ tiếp theo.
- **FR-008**: App giữ bản sao các đơn đã tải trên máy để xem được khi mất mạng, kèm thời điểm cập nhật cuối. Đăng xuất xóa bản sao này.
- **FR-009**: Máy chủ gửi thông báo đẩy tới nhân viên khi: được chia đơn (gộp một thông báo cho mỗi lần chia), bị lấy lại đơn, đơn bị hủy, đơn đổi ngày, giờ hoặc địa chỉ. Không gửi khi thao tác không làm đổi gì.
- **FR-010**: Bấm thông báo mở app đúng chỗ: danh sách ngày tương ứng, hoặc chi tiết đơn khi thông báo nói về một đơn.
- **FR-011**: Mỗi lần đăng nhập, app đăng ký nhận thông báo cho đúng người và máy đó; đăng xuất hoặc bị khóa thì máy đó thôi nhận.
- **FR-012**: Chi tiết đơn trên app có khách, các số điện thoại, địa chỉ, quận/huyện, ngày dương, ngày âm, giờ, gói, hàng hóa và số lượng, tiền cọc, ghi chú, trạng thái, lịch sử liên hệ.
- **FR-013**: Nhân viên bấm Gọi khách để mở trình gọi điện với số đã chọn, rồi ghi kết quả Đã gọi được hoặc Chưa gọi được, ghi chú không bắt buộc, tối đa 500 ký tự.
- **FR-014**: Đã gọi được chuyển đơn sang Đã liên hệ. Chưa gọi được giữ trạng thái và tăng số lần thử.
- **FR-015**: Ghi liên hệ lúc mất mạng được lưu trên máy, hiện rõ là chưa đồng bộ, tự gửi khi có mạng, mỗi bản ghi chỉ được lưu một lần ở máy chủ dù gửi lại nhiều lần.
- **FR-016**: Máy chủ chỉ cho nhân viên đọc và ghi đơn đang được chia cho chính mình; đơn khác trả về như không tồn tại. Chỉ quản lý được chia, chia lại, bỏ chia.
- **FR-017**: Quản lý sửa hoặc hủy được đơn đã chia như ở Phase 2; người đang giữ đơn được báo theo FR-009.
- **FR-018**: App nhân viên tạm ẩn các chức năng chạy trên dữ liệu cục bộ: tự thêm đơn, bắt đầu và kết thúc ca, hoàn thành đơn với km và tiền tip, màn thu nhập. Các chức năng này quay lại ở Phase 5 và 6, chạy trên dữ liệu máy chủ. Đơn cục bộ cũ trên máy không còn hiện và không bị gửi lên máy chủ.
- **FR-020**: Nhân viên từ chối được đơn Đã chia hoặc Đã liên hệ của mình, bắt buộc gõ lý do từ 3 tới 500 ký tự. Đơn về Mới, bỏ người giữ, đặt lại số lần chưa gọi được, ghi lịch sử loại Từ chối kèm lý do. Phase 5 sẽ khóa từ chối khi đơn đã sang Đang đi.
- **FR-021**: Đơn bị trả về mang dấu "Bị trả về" trên danh sách và chi tiết đơn của quản lý, kèm lý do, người trả, giờ trả, cho tới khi được chia lại hoặc bị hủy. Danh sách đơn có bộ lọc "Bị trả về".
- **FR-022**: Từ chối cần có mạng: gửi thẳng lên máy chủ, không xếp hàng chờ như ghi liên hệ, vì quản lý cần biết ngay để chia lại.
- **FR-023**: Màn Giao Hàng của nhân viên có hai mục: "Chờ liên hệ" gồm mọi đơn Đã chia chưa liên hệ được, sát ngày nhất lên đầu, có nút Gọi và Từ chối ngay trên thẻ; "Theo ngày" xem từng ngày theo bản thiết kế đã duyệt, mặc định là ngày mai. Giao diện theo bộ thiết kế đã duyệt ở `specs/004-courier-screens/screens/`.
- **FR-019**: Trạng thái đơn trên app và trang quản lý luôn có chữ đi kèm màu; thông báo và màn mới đạt các chuẩn đã có: vùng bấm tối thiểu 44 điểm, không tràn ở màn 320 điểm và chữ 1,5 lần.

### Key Entities

- **Đơn**: thêm người được chia, thời điểm chia, trạng thái mới Đã chia và Đã liên hệ, số lần chưa gọi được.
- **Lịch sử đơn**: một dòng cho mỗi lần chia, chia lại, bỏ chia, từ chối, hủy, sửa thông tin quan trọng hoặc ghi liên hệ; gồm người làm, thời điểm, người nhận cũ và mới, kết quả, ghi chú.
- **Lần liên hệ**: thuộc một đơn và một nhân viên; kết quả đã gọi được hoặc chưa gọi được; số đã gọi; ghi chú; thời điểm trên máy; mã chống trùng khi gửi lại.
- **Đăng ký nhận thông báo**: gắn một người với một máy; tạo khi đăng nhập, bỏ khi đăng xuất hoặc khi máy chủ thông báo không còn hợp lệ.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Quản lý chia 10 đơn đã lọc theo một quận/huyện cho một nhân viên trong không quá 3 thao tác và dưới 30 giây.
- **SC-002**: Khi điện thoại có mạng, 95% thông báo chia đơn tới máy nhân viên trong vòng 10 giây sau khi quản lý bấm chia.
- **SC-003**: Sau khi chia, chia lại hoặc bỏ chia, app nhân viên phản ánh đúng danh sách ở lần mở app hoặc làm mới kế tiếp, không còn đơn của người khác trong mọi trường hợp đã kiểm thử.
- **SC-004**: Khi mất mạng, nhân viên vẫn mở được danh sách và chi tiết mọi đơn đã tải, và ghi được kết quả liên hệ; 100% bản ghi chờ được gửi đúng một lần khi có mạng lại.
- **SC-005**: Mọi thao tác chia đơn và mọi truy cập đơn của người khác bằng tài khoản nhân viên đều bị từ chối trong test phân quyền.
- **SC-007**: Nhân viên trả một đơn về quản lý trong không quá 3 thao tác kể từ màn Chờ liên hệ; quản lý thấy dấu "Bị trả về" ở lần tải danh sách kế tiếp.
- **SC-006**: Quản lý biết đơn nào trong ngày mai chưa có ai liên hệ chỉ bằng một lần lọc trên danh sách đơn.

## Assumptions

- Luồng nghiệp vụ chủ dự án chốt ngày 2026-11-09: sale chốt đơn trong ngày gửi về quản lý (phase sau), quản lý chia đơn trước một ngày, nhân viên gọi khách từ màn Chờ liên hệ và từ chối được đơn không nhận nổi để quản lý chia lại. Quản lý không nhận thông báo đẩy khi có đơn bị trả về ở phase này, chỉ thấy dấu "Bị trả về" trên trang quản lý.

- Quy mô hiện tại là 1 quản lý và vài nhân viên, mỗi ngày dưới 100 đơn.
- Phase 3 chưa có bước xuất phát, nên "trước khi xuất phát" nghĩa là ở mọi trạng thái Đã chia và Đã liên hệ. Phase 5 sẽ khóa chia lại khi đơn đã sang Đang đi.
- Một đơn chỉ thuộc về một nhân viên tại một thời điểm.
- Thông báo đẩy dùng dịch vụ thông báo của Firebase do máy chủ gửi, theo quyết định trong kế hoạch tổng. Chủ dự án đã tạo dự án Firebase dùng cho phát triển ngày 2026-11-08; cấu hình chỉ nằm trên máy, không vào git. Khi máy chưa có cấu hình (CI, máy khác), máy chủ dùng bộ gửi giả: chạy đủ logic chọn người nhận và nội dung, ghi lại thông báo lẽ ra được gửi. SC-002 được kiểm chứng bằng thông báo thật trên máy Android.
- Gọi khách dùng trình gọi điện của điện thoại; app không ghi âm hay tự đo thời lượng cuộc gọi.
- Thông báo chỉ gửi cho nhân viên. Quản lý xem kết quả trên trang quản lý, không nhận thông báo đẩy.
- iOS chưa kiểm chứng được vì chưa có máy Mac có Xcode; thông báo được kiểm chứng trên Android.
- Mọi dữ liệu dùng trong phát triển và test là dữ liệu giả.
- Chủ dự án chốt FR-018 ngày 2026-11-08: tạm ẩn chức năng cục bộ để chỉ còn một nguồn dữ liệu và giữ nguyên tắc tiền do máy chủ tính.
