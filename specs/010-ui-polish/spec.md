# Feature Specification: Tối ưu cảm giác dùng app nhân viên

**Feature Branch**: `010-ui-polish`

**Created**: 2026-11-11

**Status**: Draft

**Input**: User description: "Tối ưu UI/UX app nhân viên. (1) Đăng nhập → màn chính liền mạch: bấm OK thì đóng khung nhập, hiện vòng tròn tải, tải sẵn đơn hôm nay xong mới chuyển vào màn chính; lỗi thì quay lại khung nhập kèm thông báo. (2) Vuốt danh sách mượt: đo trên máy thật trước, mục tiêu không khung nào quá 16 ms khi vuốt ~20 đơn có vài thẻ đang chớp; giữ vị trí khi tải lại, thẻ thêm/bớt có hiệu ứng ngắn. (3) Kéo đổi thứ tự có cảm giác cầm lên: thẻ nổi lên có bóng, rung nhẹ khi bắt đầu kéo. (4) Màn 90/120 Hz chạy đúng tần số cao. (5) Bản cài thật kết nối được máy chủ trong mạng nhà (chỉ địa chỉ mạng nội bộ, máy chủ thật vẫn mã hóa), có lệnh build bản cài thật để thử trên máy thật. Không đổi backend."

Bối cảnh (2026-11-11): chủ dự án thử bản cài trên máy thật (bản debug) và thấy (a) từ đăng nhập sang màn chính bị đơ, màn chính hiện trống rồi đơn mới bật ra; (b) vuốt danh sách đơn bị giật. Feature này không thêm chức năng nghiệp vụ, chỉ làm cho các màn sẵn có của Phase 4, 5 và feature 009 chạy mượt và liền mạch.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Đăng nhập xong vào thẳng màn chính đã có đơn (Priority: P1)

Nhân viên nhập số điện thoại, mật khẩu rồi bấm Đăng nhập. Khung nhập đóng lại, giữa màn hiện vòng tròn tải. App kiểm tra tài khoản và tải sẵn đơn hôm nay; xong thì hoạt ảnh mở màn hiện có (xe chạy đi, giấy xé ra) chạy liền mạch và lộ ra màn chính đã có đơn nằm sẵn, không có khoảng màn trống hay đơn bật ra sau.

**Why this priority**: Đây là ấn tượng đầu tiên mỗi lần vào app; cảm giác đơ ở bước này làm nhân viên tưởng app lỗi và bấm lại nhiều lần.

**Independent Test**: Đăng nhập với tài khoản có 3 đơn hôm nay: sau khi bấm Đăng nhập thấy khung nhập đóng, vòng tròn tải, rồi hoạt ảnh mở màn lộ ra màn chính với đủ 3 thẻ ngay khung hình đầu tiên. Đăng nhập sai mật khẩu: khung nhập mở lại, giữ số điện thoại, báo lỗi.

**Acceptance Scenarios**:

1. **Given** khung đăng nhập đã nhập đủ, **When** bấm Đăng nhập, **Then** khung nhập đóng, màn chờ có vòng tròn tải và dòng "Đang vào…" hiện ngay (trong 100 ms), các nút không bấm lại được.
2. **Given** đăng nhập đúng và tải được đơn, **When** tải xong, **Then** hoạt ảnh mở màn hiện có (Phase 3) mới bắt đầu chạy, không khựng; tab Đang giao đã có đủ thẻ ngay khi bắt đầu lộ ra, không có vòng tải thứ hai trên màn chính.
3. **Given** đăng nhập đúng nhưng tải đơn chậm, **When** quá 8 giây chưa xong, **Then** vẫn vào màn chính (dùng dữ liệu đã lưu trên máy nếu có), màn chính tiếp tục tải như hiện nay; không bắt nhân viên chờ vô hạn.
4. **Given** đăng nhập đúng nhưng mất mạng lúc tải đơn, **Then** vào màn chính với dữ liệu đã lưu kèm dòng báo "Đang xem dữ liệu lúc …" như hiện nay.
5. **Given** sai mật khẩu, tài khoản bị khóa hoặc mất mạng lúc đăng nhập, **Then** vòng tải ẩn, khung nhập trượt lên lại, giữ số điện thoại đã nhập, xóa mật khẩu, hiện thông báo lỗi với nội dung như hiện nay.
6. **Given** tài khoản phải đổi mật khẩu lần đầu, **Then** sau vòng tải chuyển sang màn đổi mật khẩu như hiện nay (không tải đơn trước).
7. **Given** thiết bị bật giảm chuyển động, **Then** hoạt ảnh mở màn bỏ qua như hiện nay, màn chính hiện ngay khi tải xong.

---

### User Story 2 - Vuốt danh sách đơn mượt (Priority: P1)

Nhân viên vuốt lên xuống danh sách đơn ở cả hai tab, kể cả khi có vài thẻ đang chớp vàng hoặc đỏ, mà danh sách chạy êm theo tay, không khựng.

**Why this priority**: Nhân viên vuốt danh sách liên tục trong ngày, thường bằng một tay khi đứng ngoài đường; giật làm khó đọc và dễ bấm nhầm thẻ.

**Independent Test**: Trên điện thoại của chủ dự án, bản cài thật, tài khoản có 20 đơn hôm nay (3 thẻ gần trễ, 2 thẻ trễ) và 20 đơn chờ liên hệ: vuốt nhanh lên xuống mỗi tab 10 giây, công cụ đo ghi nhận không khung hình nào vẽ quá thời gian của một khung (16 ms ở 60 Hz).

**Acceptance Scenarios**:

1. **Given** bản cài thật, 20 đơn có 5 thẻ đang chớp, **When** vuốt liên tục 10 giây ở tab Đang giao, **Then** không có khung hình nào trễ (đo bằng công cụ đo hiệu năng, ghi số liệu trước và sau vào báo cáo kiểm chứng).
2. **Given** 20 đơn chờ liên hệ, **When** vuốt liên tục 10 giây ở tab Chờ liên hệ, **Then** không có khung hình nào trễ.
3. **Given** có thẻ đang chớp, **When** đứng yên không vuốt, **Then** chỉ thẻ đang chớp được vẽ lại, các thẻ khác không bị vẽ lại theo nhịp chớp.
4. **Given** đang vuốt, **When** tới lúc tự tải lại định kỳ, **Then** việc tải lại hoãn tới khi ngừng vuốt, danh sách không bị dựng lại giữa lúc tay đang kéo.
5. **Given** đang xem giữa danh sách, **When** tải lại xong (kéo xuống, tự tải, hay có mạng lại), **Then** vị trí đang xem giữ nguyên; đơn mới thêm hiện ra bằng hiệu ứng ngắn khoảng 200 ms thay vì bật ra; đơn bị lấy lại biến mất ngay mà các thẻ còn lại không nhảy vị trí.
6. **Given** thiết bị bật giảm chuyển động, **Then** thẻ mới thêm hiện ngay, không có hiệu ứng.

---

### User Story 3 - Kéo đổi thứ tự có cảm giác cầm thẻ lên (Priority: P2)

Giữ lâu một thẻ chưa giao, máy rung nhẹ, thẻ nổi lên (hơi to hơn, có bóng đổ) và đi theo tay; các thẻ khác trượt êm nhường chỗ; thả tay thì thẻ hạ xuống vị trí mới.

**Why this priority**: Kéo thẻ là thao tác ít dùng hơn vuốt, nhưng thiếu phản hồi khiến nhân viên không biết đã "cầm" được thẻ chưa.

**Independent Test**: Giữ lâu thẻ số 3: cảm thấy rung, thẻ nổi lên có bóng; kéo lên trên thẻ số 2 và thả: thẻ hạ xuống, thứ tự đổi và được lưu như feature 009.

**Acceptance Scenarios**:

1. **Given** thẻ chưa giao ở tab Đang giao hoặc màn Xem tuyến, **When** giữ lâu đủ để bắt đầu kéo, **Then** máy rung nhẹ một lần (nếu máy cho phép rung) và thẻ nổi lên: to hơn khoảng 3%, có bóng đổ, nền giữ nguyên màu trạng thái.
2. **Given** đang kéo, **Then** các thẻ khác trượt nhường chỗ mượt, không có khung hình trễ.
3. **Given** thả tay, **Then** thẻ hạ xuống vị trí mới trong khoảng 200 ms rồi mất bóng; thứ tự lưu như feature 009.
4. **Given** thẻ đã giao, **When** giữ lâu, **Then** không rung, không nổi lên, như feature 009 (thẻ đã giao không kéo được).
5. **Given** thiết bị bật giảm chuyển động, **Then** thẻ vẫn có bóng khi đang kéo nhưng không có hiệu ứng phóng to hay hạ xuống.

---

### User Story 4 - Màn hình tần số cao chạy đúng tần số (Priority: P3)

Trên điện thoại có màn 90 Hz hoặc 120 Hz, app chạy ở tần số cao nhất màn hình hỗ trợ thay vì bị khóa ở 60 Hz, nên vuốt trông mượt hơn.

**Why this priority**: Cải thiện thấy được trên nhiều máy Android tầm trung hiện nay, nhưng không ảnh hưởng tới máy 60 Hz.

**Independent Test**: Trên máy có màn 120 Hz, mở app, công cụ đo tần số làm tươi của máy (hoặc công cụ đo hiệu năng) báo app chạy 120 Hz khi vuốt.

**Acceptance Scenarios**:

1. **Given** máy có màn tần số cao, **When** mở app, **Then** app xin chạy ở tần số cao nhất màn hỗ trợ ở độ phân giải hiện tại.
2. **Given** máy chỉ có 60 Hz hoặc hệ thống từ chối (ví dụ đang tiết kiệm pin), **Then** app chạy bình thường ở 60 Hz, không báo lỗi.
3. **Given** chạy ở tần số cao, **Then** tiêu chí không khung hình trễ của User Story 2 tính theo thời gian một khung của tần số đó (8,3 ms ở 120 Hz); nếu không đạt thì báo cáo kiểm chứng ghi rõ số liệu và tiêu chí 60 Hz vẫn phải đạt.

---

### User Story 5 - Cài bản thật lên điện thoại để thử với máy chủ trong mạng nhà (Priority: P1)

Chủ dự án chạy một lệnh để tạo bản cài thật (không phải bản gỡ lỗi), cài lên điện thoại và dùng với máy chủ đang chạy trên máy tính trong mạng nhà. Khi lên máy chủ thật, kết nối vẫn bắt buộc mã hóa.

**Why this priority**: Không có bản cài thật thì không đo được độ mượt đúng (User Story 2, 3, 4), vì bản gỡ lỗi luôn chậm hơn nhiều lần. Đây là điều kiện để kiểm chứng các story khác.

**Independent Test**: Chạy lệnh build trong README với địa chỉ máy chủ `http://<IP máy tính>:3000`, cài lên điện thoại, đăng nhập được và thấy đơn. Build với `http://` của một tên miền ngoài mạng nội bộ thì lệnh build dừng báo lỗi.

**Acceptance Scenarios**:

1. **Given** README có lệnh build bản cài thật, **When** chạy với địa chỉ máy chủ trong mạng nội bộ, **Then** có file cài đặt trong thư mục Downloads, cài đè lên bản đang có trên máy mà không cần gỡ.
2. **Given** bản cài thật build trỏ tới `http://` của một địa chỉ mạng nội bộ (192.168.x.x, 10.x.x.x, 172.16–31.x.x, localhost, 10.0.2.2 của máy ảo), **Then** kết nối được tới đúng máy chủ đó; kết nối `http://` tới địa chỉ khác vẫn bị chặn.
3. **Given** lệnh build bản thật với `http://` của địa chỉ ngoài mạng nội bộ, **Then** build dừng và báo lỗi; với `https://` thì build bình thường.
4. **Given** bản cài thật, **Then** không có công cụ gỡ lỗi, dung lượng nhỏ hơn rõ rệt bản gỡ lỗi.

---

### Edge Cases

- Bấm Đăng nhập hai lần liên tiếp: chỉ gửi một lần đăng nhập, màn chờ không mở hai lần.
- Đang ở màn chờ thì tắt màn hình hoặc chuyển app: quay lại vẫn tiếp tục, tải xong thì vào màn chính.
- Đăng nhập xong nhưng tài khoản không có đơn nào: vào màn chính với trạng thái "Hôm nay chưa có đơn giao" như feature 009, không chờ thêm.
- Mở app khi đã đăng nhập từ trước (không qua khung nhập): tải sẵn đơn chạy song song với hoạt ảnh vào; thường xong trước khi hoạt ảnh vào kết thúc nên không thấy vòng tải, chưa xong thì hiện vòng tải tới khi xong (tối đa 8 giây).
- Có lượt đang chạy dở từ trước khi đăng xuất: sau khi đăng nhập lại, thẻ đang chạy hiện đúng như feature 009 ngay khung hình đầu.
- Danh sách thay đổi trong lúc đang kéo thẻ: giữ quy tắc hoãn tải lại khi đang kéo của feature 009.
- Máy không có bộ rung hoặc người dùng tắt rung: bỏ qua rung, không báo lỗi.
- IP máy tính trong mạng nhà đổi: build lại với IP mới như hiện nay (tự tìm máy chủ trong mạng nhà nằm ngoài phạm vi).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Khi bấm Đăng nhập, app đóng khung nhập và hiện màn chờ có vòng tròn tải trong 100 ms; trong lúc chờ không bấm lại được.
- **FR-002**: Sau khi đăng nhập đúng, app nhân viên tải sẵn đơn hôm nay (và tuyến hôm nay) trước khi hiện màn chính; giới hạn chờ tối đa 8 giây, quá thì vào màn chính với dữ liệu đang có.
- **FR-003**: Màn chính chỉ được dựng sau khi tải sẵn xong, và hoạt ảnh mở màn hiện có (xe chạy đi, giấy xé) chỉ bắt đầu sau khi màn chính dựng xong; khung hình đầu tiên của màn chính đã có đủ thẻ của dữ liệu vừa tải. Giữ hoạt ảnh đã duyệt ở Phase 3, không thay bằng mờ dần (research R1).
- **FR-004**: Đăng nhập lỗi thì ẩn vòng tải, khung nhập trượt lên lại, giữ số điện thoại, xóa mật khẩu, hiện thông báo lỗi với nội dung như hiện nay.
- **FR-005**: Trang quản lý web dùng trang đăng nhập riêng (không có hoạt ảnh mở đầu) nên không đổi gì; phần dùng chung trong package chung chỉ thêm tham số tùy chọn, không truyền thì hành vi như cũ.
- **FR-006**: Khi thẻ chớp, chỉ màu nền của thẻ đó được vẽ lại; chữ, nút và các thẻ khác không được dựng hay vẽ lại theo nhịp chớp.
- **FR-007**: Tab Chờ liên hệ chỉ dựng các thẻ sắp lên màn hình, như tab Đang giao.
- **FR-008**: Tự tải lại định kỳ hoãn khi người dùng đang vuốt hoặc đang kéo thẻ, và chạy ngay khi ngừng.
- **FR-009**: Tải lại xong giữ nguyên vị trí đang xem; thẻ mới thêm vào hiện bằng hiệu ứng mờ dần và giãn ra khoảng 200 ms (tắt khi giảm chuyển động); thẻ bị bỏ biến mất ngay nhưng danh sách không nhảy vị trí (research R4).
- **FR-010**: Bắt đầu kéo thẻ thì rung nhẹ một lần và thẻ nổi lên (to hơn khoảng 3%, có bóng đổ); thả thì hạ xuống trong khoảng 200 ms. Áp dụng cho tab Đang giao và màn Xem tuyến.
- **FR-011**: App xin chạy ở tần số làm tươi cao nhất màn hình hỗ trợ; không được thì chạy bình thường.
- **FR-012**: Bản cài thật chỉ cho phép kết nối không mã hóa tới đúng máy chủ nó được build trỏ tới, và chỉ khi máy chủ đó là địa chỉ mạng nội bộ (192.168.0.0/16, 10.0.0.0/8, 172.16.0.0/12, localhost, 127.0.0.1, 10.0.2.2); mọi địa chỉ khác bắt buộc mã hóa. Build bản thật trỏ tới `http://` ngoài mạng nội bộ thì dừng báo lỗi (research R7).
- **FR-013**: README có lệnh build bản cài thật kèm địa chỉ máy chủ, chép file cài vào Downloads; bản cài thật cài đè được lên bản đang dùng.
- **FR-014**: Trước khi sửa phần vuốt (FR-006 đến FR-009), đo trên máy thật bằng bản đo hiệu năng và ghi số khung hình trễ, thời gian khung chậm nhất vào báo cáo kiểm chứng; sau khi sửa đo lại cùng kịch bản.
- **FR-015**: Mọi chức năng, màu, chữ và luồng dữ liệu của feature 009 giữ nguyên; không đổi backend.

### Key Entities

Không có dữ liệu mới. Feature chỉ đổi cách hiển thị và cách app đóng gói.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Từ lúc bấm Đăng nhập tới lúc màn chính hiện đủ thẻ không có khoảng màn trống hay thẻ bật ra sau, hoạt ảnh mở màn không có khung hình trễ; với mạng nhà bình thường, thời gian chờ ở vòng tải dưới 2 giây cho 20 đơn.
- **SC-002**: Vuốt liên tục 10 giây mỗi tab với 20 đơn (5 thẻ đang chớp) trên điện thoại của chủ dự án: 0 khung hình trễ ở 60 Hz.
- **SC-003**: Khi đứng yên có thẻ đang chớp, số thẻ được vẽ lại mỗi nhịp đúng bằng số thẻ đang chớp.
- **SC-004**: Bản cài thật có dung lượng dưới một nửa bản gỡ lỗi (hiện 148 MB) và đăng nhập được với máy chủ trong mạng nhà.
- **SC-005**: Chủ dự án thử trên máy thật và xác nhận đăng nhập, vuốt, kéo thẻ "mượt, không đơ" ở cả hai tab.
- **SC-006**: Toàn bộ test hiện có của feature 009 và các phase trước vẫn đạt.

## Assumptions

- Thiết bị kiểm chứng chính là điện thoại Android của chủ dự án; máy ảo trên máy tính không dùng để đo độ mượt.
- Bản cài thật ký bằng khóa gỡ lỗi như hiện nay để cài đè được; khóa ký phát hành chính thức thuộc phase phát hành, ngoài phạm vi.
- Thời gian chờ tối đa 8 giây ở màn chờ đăng nhập là mặc định hợp lý cho mạng di động chậm; không cần chỉnh trong Cài đặt.
- "Đơn hôm nay" tải trước gồm danh sách đơn đang giữ và tuyến hôm nay; tuyến các ngày tới vẫn tải sau như hiện nay.
- iOS chưa được kiểm chứng ở phase này (chưa có thiết bị); yêu cầu mã hóa trên iOS giữ mặc định của hệ thống.
- App tự tìm máy chủ trong mạng nhà khi IP đổi nằm ngoài phạm vi; vẫn build lại với IP mới.
