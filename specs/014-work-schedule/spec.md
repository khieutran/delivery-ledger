# Feature Specification: Lịch làm việc theo tuần

**Feature Branch**: `014-work-schedule`

**Created**: 2026-11-15

**Status**: Draft

**Input**: User description: "Phase 8 (theo docs/master-plan.md): lịch làm việc, nhân viên đăng ký theo tuần. Nhân viên giao (app Android) đăng ký ngày và ca có thể đi giao cho tuần tới, xem lại và sửa trước hạn chót. Quản lý (trang web) xem lịch cả tuần của mọi nhân viên, duyệt hoặc điều chỉnh; khi chia đơn thì thấy nhân viên nào có lịch ngày đó, được cảnh báo khi chia cho người không đăng ký. Nhân viên nhận thông báo khi lịch được duyệt hoặc bị đổi và nhắc đăng ký khi sắp tới hạn. Xem được khi mất mạng bằng bản đã tải gần nhất. Dữ liệu giả."

## Bối cảnh

- Quản lý chia đơn cho nhân viên ở màn Đơn hàng (chọn nhiều đơn, chọn nhân viên). Hiện quản lý không biết ngày đó nhân viên nào rảnh, phải hỏi riêng qua điện thoại hoặc tin nhắn.
- Đơn có ngày và giờ có mặt; lễ cúng rơi vào cả sáng, chiều và tối.
- App nhân viên có ba tab: Giao Hàng, Thu nhập, Khác. Thông báo đẩy đã có (chia đơn, đổi đơn, thông báo công ty).
- Quy mô: 1 quản lý, vài nhân viên giao, dữ liệu giả.

**Quyết định của chủ dự án (2026-11-15):**
- **Đổi lịch trước 1 ngày**: mỗi ngày khóa lúc 12:00 của ngày hôm trước, vì đơn được gửi cho nhân viên trước 1 ngày để kiểm. Ví dụ thứ Hai muốn đổi lịch thứ Ba thì phải đổi trước 12:00 thứ Hai; sau 12:00 chỉ đổi được từ thứ Tư trở đi. Chủ nhật là lúc nhân viên đăng ký cho tuần kế tiếp.
- **Gửi là có hiệu lực**, quản lý không cần duyệt; quản lý chỉ sửa khi cần.
- **Chặn chia đơn** cho nhân viên không đăng ký đúng ca của đơn.
- **Chỉ hai ca: sáng và chiều**, không có ca tối.
- **Màn quản lý hiện theo tuần**; bấm vào một ngày thì thấy tên những người làm ca sáng và ca chiều.
- App nhân viên chỉ thêm mục **Lịch làm việc** ở tab Khác; màn Giao Hàng không đổi.
- Giữ link **"Điền nhanh: đủ 2 ca cả tuần"** của quản lý cho người chưa đăng ký, và hai nút **"Chọn cả tuần"**, **"Nghỉ cả tuần"** của nhân viên.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Nhân viên đăng ký lịch tuần tới (Priority: P1)

Chủ nhật, nhân viên mở app, chọn tuần tới, đánh dấu ca sáng, ca chiều của từng ngày mình đi giao được, có thể ghi chú ngắn cho ngày (ví dụ "chiều về trước 17:00"), rồi gửi. Trong tuần nhân viên vẫn đổi được lịch của một ngày cho tới 12:00 ngày hôm trước.

**Why this priority**: Không có lịch đăng ký thì các phần còn lại (quản lý xem, chia đơn theo lịch) không có dữ liệu.

**Independent Test**:
1. Nhân viên mở Lịch làm việc, tuần 16/11–22/11, chọn sáng và chiều thứ Hai, chiều thứ Bảy, ghi chú thứ Bảy "về trước 20:00", gửi.
2. Mở lại thấy đúng các ca đã chọn và ghi chú; sửa bỏ chiều thứ Hai, gửi lại.
3. Quản lý thấy bản mới nhất.

**Acceptance Scenarios**:

1. **Given** nhân viên chưa đăng ký tuần tới, **When** mở Lịch làm việc, **Then** thấy 7 ngày của tuần tới, mỗi ngày hai ô Sáng, Chiều đều trống; mỗi ngày ghi "Đổi được tới 12:00 <ngày hôm trước>".
2. **Given** nhân viên đã chọn các ca, **When** bấm Gửi, **Then** lịch được lưu và có hiệu lực ngay, màn ghi "Đã gửi lúc …".
3. **Given** thứ Hai 10:00, **When** nhân viên đổi lịch thứ Ba và gửi, **Then** lịch thứ Ba đổi.
4. **Given** thứ Hai 12:30, **When** nhân viên mở tuần, **Then** thứ Hai và thứ Ba đã khóa (chỉ xem, có biểu tượng khóa và lời nhắc "Muốn đổi, báo quản lý"); từ thứ Tư trở đi vẫn đổi được.
5. **Given** nhân viên đã có đơn được chia vào chiều thứ Tư, **When** bỏ ca chiều thứ Tư, **Then** không bỏ được, kèm lời báo "Đã có đơn ca này, báo quản lý để chia lại".
6. **Given** nhân viên không đi được tuần nào, **When** gửi lịch không chọn ca nào, **Then** hệ thống ghi nhận "Nghỉ cả tuần" (khác với chưa đăng ký).
7. **Given** đang mất mạng, **When** nhân viên mở Lịch làm việc, **Then** thấy bản đã tải gần nhất kèm giờ tải; nút Gửi báo cần có mạng.

---

### User Story 2 - Quản lý xem lịch cả tuần và điều chỉnh (Priority: P1)

Quản lý mở mục Lịch làm việc trên trang web, thấy lịch theo tuần: bảy ngày, mỗi ngày ghi số người ca sáng, ca chiều. Bấm vào một ngày thì thấy tên những người làm ca sáng, ca chiều, ghi chú của họ, người nghỉ và người chưa đăng ký; sửa lịch của một nhân viên ngay tại đó khi cần (ví dụ nhân viên gọi báo đổi sau giờ khóa).

**Why this priority**: Đây là lý do có lịch: quản lý biết ngày nào đủ người, ngày nào thiếu để nhận đơn hoặc sắp xếp.

**Independent Test**:
1. Hai nhân viên đã đăng ký, một nhân viên chưa.
2. Quản lý mở tuần 16/11–22/11: mỗi ngày ghi số người ca sáng, ca chiều; tuần có người chưa đăng ký thì có dòng báo kèm tên.
3. Bấm thứ Ba: thấy tên người làm ca sáng, ca chiều, người nghỉ, người chưa đăng ký.
4. Quản lý thêm ca chiều thứ Ba cho một nhân viên (kể cả khi ngày đó đã khóa với nhân viên); nhân viên đó nhận thông báo.

**Acceptance Scenarios**:

1. **Given** quản lý mở Lịch làm việc, **When** chọn một tuần, **Then** thấy bảy ngày, mỗi ngày ghi số người ca sáng, ca chiều; ngày đang chọn hiện chi tiết bên cạnh.
2. **Given** quản lý bấm một ngày, **When** xem chi tiết, **Then** thấy tên người làm ca sáng, tên người làm ca chiều (kèm ghi chú), người nghỉ ngày đó và người chưa đăng ký tuần đó.
3. **Given** quản lý sửa ca của một nhân viên trong chi tiết ngày, **When** lưu, **Then** lịch đổi (không bị giờ khóa chặn), ghi người sửa và giờ sửa, nhân viên nhận thông báo "Lịch làm việc đã được điều chỉnh".
4. **Given** nhân viên đã có đơn được chia vào một ca, **When** quản lý bỏ ca đó, **Then** không bỏ được cho tới khi các đơn đó được chia lại hoặc bỏ chia; hệ thống nêu các đơn đó.

---

### User Story 3 - Chia đơn theo lịch (Priority: P1)

Khi chia đơn, danh sách chọn nhân viên cho biết ai có lịch đúng ca của đơn. Người không đăng ký ca đó thì không chọn được.

**Why this priority**: Đây là chỗ lịch tạo ra giá trị hằng ngày: chia đúng người có mặt, tránh đơn bị trả về.

**Independent Test**:
1. Đơn ngày 17/11 lúc 16:00 (ca chiều). Nhân viên A đăng ký chiều 17/11, nhân viên B không.
2. Quản lý chọn đơn, mở chia đơn: A có nhãn "Có lịch", B có nhãn "Không đăng ký chiều 17/11".
3. B không chọn được; muốn chia cho B thì quản lý sửa lịch của B trước.

**Acceptance Scenarios**:

1. **Given** quản lý chọn một hoặc nhiều đơn để chia, **When** mở danh sách nhân viên, **Then** mỗi nhân viên có một trong ba nhãn: "Có lịch" (đủ các ca của mọi đơn đang chọn), "Thiếu lịch" (thiếu ít nhất một ca, kèm ca thiếu), "Chưa đăng ký tuần này"; người có lịch xếp lên trước.
2. **Given** nhân viên không có lịch cho ca của ít nhất một đơn đang chọn, **When** quản lý xem danh sách, **Then** người đó bị làm mờ, không chọn được, ghi lý do (ví dụ "Không đăng ký chiều 17/11"); máy chủ cũng từ chối nếu vẫn gửi yêu cầu chia.
3. **Given** đơn không có giờ có mặt, **When** chia, **Then** tính theo cả ngày (có lịch bất kỳ ca nào trong ngày là có lịch).
4. **Given** chia lại một đơn đã chia, hoặc đổi ngày giờ của đơn đã chia sang ca nhân viên không đăng ký, **When** lưu, **Then** áp dụng cùng quy tắc chặn.

---

### User Story 4 - Thông báo và nhắc lịch (Priority: P2)

Nhân viên được nhắc đăng ký vào Chủ nhật nếu chưa gửi lịch tuần kế tiếp, và nhận thông báo khi quản lý đổi lịch của mình.

**Why this priority**: Giảm việc quản lý phải nhắc từng người; nhân viên biết ngay khi lịch thay đổi.

**Independent Test**: Nhân viên chưa gửi lịch tuần tới; 08:00 Chủ nhật nhận thông báo "Đăng ký lịch tuần 16/11–22/11 trước 12:00 hôm nay"; bấm vào mở thẳng màn đăng ký.

**Acceptance Scenarios**:

1. **Given** nhân viên chưa gửi lịch tuần kế tiếp, **When** tới 08:00 Chủ nhật, **Then** nhân viên nhận một thông báo nhắc; người đã gửi không nhận.
2. **Given** quản lý sửa lịch của nhân viên, **When** lưu, **Then** nhân viên đó nhận thông báo, bấm vào mở thẳng tuần tương ứng.
3. **Given** nhân viên bị khóa tài khoản, **When** tới giờ nhắc, **Then** không nhận nhắc.

---

### Edge Cases

- Nhân viên mới tạo giữa tuần: đăng ký được các ngày chưa khóa của tuần hiện tại và cả tuần kế tiếp.
- Quản lý khóa tài khoản nhân viên: dòng của người đó ẩn khỏi bảng tuần tới; lịch cũ vẫn giữ để tra lại.
- Lịch đổi sau khi đơn đã chia: không xảy ra được, vì bỏ ca đã có đơn bị chặn (cả nhân viên lẫn quản lý).
- Đơn đã chia trước khi có phase này (chưa có lịch): giữ nguyên; quy tắc chặn chỉ áp dụng khi chia mới, chia lại hoặc đổi ngày giờ.
- Hai người cùng sửa một lịch: nếu quản lý đã sửa lịch sau khi nhân viên tải, lần gửi của nhân viên bị từ chối, app tải lại và báo "Quản lý vừa sửa lịch, xem lại rồi gửi"; chỗ quản lý sửa không bị ghi đè lặng lẽ.
- Giờ và ngày luôn theo giờ Việt Nam, kể cả khi máy hoặc máy chủ để múi giờ khác.
- Tuần tính từ thứ Hai tới Chủ nhật.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Lịch làm việc theo tuần (thứ Hai–Chủ nhật). Mỗi ngày có hai ca: sáng và chiều; mỗi ngày có thể kèm ghi chú tối đa 200 ký tự.
- **FR-002**: Nhân viên đăng ký, xem lại và sửa lịch của mình cho tuần hiện tại và tuần kế tiếp. Lịch của một ngày khóa với nhân viên lúc 12:00 ngày hôm trước (giờ Việt Nam); ngày đã khóa chỉ xem, muốn đổi phải qua quản lý.
- **FR-003**: Gửi lịch không chọn ca nào nghĩa là nghỉ cả tuần, phân biệt với chưa đăng ký.
- **FR-004**: Quản lý xem lịch theo tuần: bảy ngày, mỗi ngày số người ca sáng, ca chiều; bấm một ngày thì thấy tên người làm từng ca (kèm ghi chú), người nghỉ, người chưa đăng ký; chuyển qua lại các tuần.
- **FR-005**: Quản lý sửa lịch của bất kỳ nhân viên nào, kể cả ngày đã khóa với nhân viên; mỗi lần sửa ghi người sửa và giờ sửa.
- **FR-006**: Lịch có hiệu lực ngay khi nhân viên gửi, không cần quản lý duyệt.
- **FR-007**: Màn chia đơn hiện nhãn lịch cho từng nhân viên theo các đơn đang chọn và xếp người có lịch lên trước. Ca của đơn tính theo giờ có mặt: trước 12:00 là ca sáng, từ 12:00 trở đi (kể cả buổi tối) là ca chiều; đơn không có giờ tính theo cả ngày.
- **FR-008**: Không chia được đơn cho người không có lịch đúng ca của đơn (chia mới, chia lại, hay đổi ngày giờ đơn đã chia); máy chủ chặn, trang quản lý làm mờ và ghi lý do. Muốn chia thì quản lý sửa lịch người đó trước.
- **FR-008a**: Không bỏ được ca đang có đơn chia cho nhân viên đó (cả nhân viên lẫn quản lý); hệ thống nêu các đơn liên quan.
- **FR-009**: Nhân viên nhận thông báo đẩy khi quản lý sửa lịch của mình; bấm vào mở thẳng tuần đó.
- **FR-010**: Nhân viên đang hoạt động chưa gửi lịch tuần kế tiếp nhận một thông báo nhắc lúc 08:00 Chủ nhật; nếu máy chủ không chạy lúc đó thì nhắc khi bật lại, miễn là trước 12:00 Chủ nhật. Mỗi tuần chỉ nhắc một lần.
- **FR-011**: App nhân viên xem được lịch đã tải gần nhất khi mất mạng, kèm giờ tải; gửi hoặc sửa cần có mạng.
- **FR-011a**: Lần gửi của nhân viên chỉ thay những ngày nhân viên đổi; nếu quản lý đã sửa lịch tuần đó sau khi nhân viên tải thì lần gửi bị từ chối và app tải lại bản mới.
- **FR-012**: (đã bỏ cùng User Story 5, 2026-11-15.)
- **FR-013**: Nhân viên chỉ xem và sửa được lịch của chính mình; mọi phân quyền kiểm ở máy chủ.
- **FR-014**: Mọi ngày giờ hiển thị và tính toán theo giờ Việt Nam.

### Key Entities

- **Lịch tuần của nhân viên**: nhân viên, tuần (ngày thứ Hai), giờ gửi, người và giờ sửa gần nhất.
- **Ngày trong lịch**: ngày, ca sáng và ca chiều có/không, ghi chú.
- **Lịch sử sửa**: ai sửa, lúc nào, trước và sau (để tra khi có tranh cãi).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Nhân viên đăng ký xong lịch một tuần trong dưới 1 phút.
- **SC-002**: Từ mục Lịch làm việc, quản lý thấy ngày nào, ca nào thiếu người và ai chưa đăng ký ngay trên màn đầu, và thấy tên người làm từng ca của một ngày chỉ với một lần bấm.
- **SC-003**: 100% trường hợp chia cho người không có lịch đúng ca đều bị chặn, kể cả gửi thẳng tới máy chủ.
- **SC-004**: Thông báo đổi lịch tới máy nhân viên đang có mạng trong 1 phút.
- **SC-005**: Mất mạng vẫn xem được lịch đã tải gần nhất trong 100% trường hợp thử.
- **SC-006**: Màn 320 điểm với chữ phóng 1,5 lần trên app nhân viên và cửa sổ 1280×800 trên trang quản lý: không màn mới nào tràn chữ.

## Assumptions

- Hai ca sáng, chiều đủ cho nghiệp vụ; lễ buổi tối tính vào ca chiều; không đăng ký theo giờ cụ thể.
- Lịch là thông tin để chia đơn, không dùng để tính công hay chấm công.
- Không có đổi ca giữa các nhân viên với nhau; mọi thay đổi sau hạn qua quản lý.
- Chỉ đăng ký tuần hiện tại và tuần kế tiếp, không đăng ký xa hơn.
- Nhân viên chưa đăng ký ngày nào thì coi như không có lịch ngày đó (không chia được đơn ngày đó cho họ).
- Giữ lịch cũ để tra lại, không xóa.
- Dữ liệu giả; không tên, số điện thoại thật.
