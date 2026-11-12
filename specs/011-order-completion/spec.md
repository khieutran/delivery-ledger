# Feature Specification: Hoàn thành đơn, thu tiền và tính công (Phase 6)

**Feature Branch**: `011-order-completion`

**Created**: 2026-11-11

**Status**: Draft

**Input**: User description: "Phase 6: hoàn thành đơn và tính tiền. Sau Tới nơi, nhân viên sắp xếp bài trí rồi chụp ảnh báo cáo (ít nhất 1 ảnh), sau đó ghi thanh toán: tiền mặt (xác nhận số tiền đã nhận, mặc định là số còn phải thu = giá đơn trừ tiền cọc) hoặc chuyển khoản (VietQR của tài khoản công ty, đúng số tiền, nội dung là mã đơn; chụp màn hình chuyển khoản của khách). Xong thì đơn Hoàn thành, máy chủ tính công giao: đơn hoàn thành đầu tiên trong ngày 120.000đ, mỗi đơn sau 100.000đ, 15 km đầu miễn phí, quá 15 km 5.000đ/km; các mức giá cấu hình ở Cài đặt, có hiệu lực theo ngày, đơn đã hoàn thành giữ nguyên số tiền. Không tính tip, không có ô nhập tip. Nhân viên bấm Chốt ca cuối ngày: app hiện tiền mặt đã nhận, tiền công, tiền phải nộp. Quản lý xem đơn hoàn thành, ảnh, ca đã chốt và bấm Đã nhận tiền cho từng ca. Chịu được mất mạng như Phase 5."

Quyết định của chủ dự án (2026-11-11), trả lời câu 4 và câu 7 của `docs/master-plan.md` mục 8:

- Câu 4: giữ quy tắc công giao của app cũ (đơn đầu ngày 120.000đ, đơn sau 100.000đ, miễn 15 km đầu, 5.000đ/km), các mức cấu hình được. Không tách giá "giao" và "sắp xếp bài trí".
- Câu 7: mỗi đơn hoàn thành cộng công theo đơn; tiền mặt nhận theo đơn; cuối ngày nhân viên bấm Chốt ca, app cộng tổng và hiện tiền mặt đã nhận, tiền công, tiền phải nộp. Không tính tiền tip và bỏ ô nhập tip.

Chủ dự án duyệt spec lần 1 (2026-11-11) và sửa:

- Ảnh báo cáo bắt buộc 3–5 ảnh gồm đủ ba loại: ảnh trước (trước khi bày trí), ảnh sau (sau khi bày trí), ảnh toàn cảnh; đủ rồi mới sang bước thanh toán.
- Quản lý đối soát bằng cách tick từng đơn rồi tạo một phiếu đối soát cho các đơn đã chọn.
- Tiền phải nộp = tiền mặt đã nhận − tiền công (đồng ý).
- "Đơn đầu trong ngày" là đơn đứng đầu theo thứ tự sắp tuyến của ngày đó (tổng công của ngày không đổi dù tính đơn nào trước).
- Chốt ca chỉ bật khi có ít nhất 1 đơn hoàn thành chưa chốt và tab Đang giao không còn đơn nào chưa hoàn thành, vì cuối ngày có thể phát sinh thêm đơn.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Báo cáo bày trí và thu tiền để hoàn thành đơn (Priority: P1)

Sau khi bấm Tới nơi (Phase 5), nhân viên chụp ảnh trước khi bày trí, bày trí xong chụp ảnh sau và ảnh toàn cảnh, rồi bấm **Hoàn thành đơn**: chọn cách khách trả tiền, xác nhận. Đơn chuyển Hoàn thành, thẻ trên tab Đang giao ghi "Hoàn thành HH:mm" kèm tiền công của đơn.

**Why this priority**: Đây là mắt xích cuối của luồng đơn (master-plan bước 7–9); thiếu nó thì không đơn nào đi trọn được và không có số liệu tiền.

**Independent Test**: Đơn giá 1.500.000đ, cọc 500.000đ, đã Tới nơi: chụp ảnh trước, ảnh sau, ảnh toàn cảnh, chọn Tiền mặt, giữ số mặc định 1.000.000đ, xác nhận → đơn Hoàn thành; quản lý thấy 3 ảnh có nhãn và "Tiền mặt 1.000.000đ".

**Acceptance Scenarios**:

1. **Given** đơn đã Tới nơi, **When** nhân viên mở chi tiết đơn hoặc thẻ trên tab Đang giao, **Then** có nút chính **Ảnh báo cáo** (chưa đủ ảnh) hoặc **Hoàn thành đơn** (đã đủ ảnh); đơn chưa Tới nơi thì không có.
2. **Given** màn Ảnh báo cáo, **Then** có ba ô bắt buộc có nhãn **Ảnh trước** (trước khi bày trí), **Ảnh sau** (sau khi bày trí), **Ảnh toàn cảnh**, và tối đa 2 ảnh thêm; mỗi ô chụp, xem lại, chụp lại được; ảnh ghi kèm thời điểm chụp và vị trí nếu máy có. Ảnh trước chụp được ngay sau Tới nơi, các ảnh còn lại chụp sau đó, không bắt buộc chụp cùng một lần.
3. **Given** chưa đủ ba ô bắt buộc, **Then** không sang được bước thanh toán; màn ghi rõ còn thiếu ảnh nào (ví dụ "Còn thiếu: Ảnh sau, Ảnh toàn cảnh").
4. **Given** bước Thanh toán, **Then** app hiện giá đơn, tiền cọc và **Còn phải thu** = giá trừ cọc (không âm), cùng ba lựa chọn: Tiền mặt, Chuyển khoản, và Không thu thêm (chỉ hiện khi còn phải thu bằng 0).
5. **Given** chọn Tiền mặt, **Then** ô "Tiền mặt đã nhận" điền sẵn số còn phải thu; nhân viên sửa được; số khác số còn phải thu thì bắt buộc ghi lý do ngắn (ví dụ "khách trả thiếu 50.000đ").
6. **Given** chọn Chuyển khoản, **Then** app hiện mã VietQR của tài khoản công ty với đúng số còn phải thu và nội dung là mã đơn, kèm tên ngân hàng, số tài khoản, tên chủ tài khoản để khách chuyển tay; nhân viên phải chụp ảnh màn hình chuyển khoản thành công của khách (1 ảnh) mới xác nhận được.
7. **Given** đã đủ ảnh và thanh toán, **When** bấm Xác nhận hoàn thành, **Then** đơn Hoàn thành; trên app thẻ đơn chuyển màu đã giao với nhãn "Hoàn thành HH:mm · công X đ"; không còn sửa ảnh hay thanh toán từ app.
8. **Given** không có tài khoản ngân hàng trong Cài đặt, **Then** lựa chọn Chuyển khoản báo "Công ty chưa cài tài khoản nhận tiền" và không cho chọn.
9. **Given** đơn bị quản lý lấy lại hoặc hủy trước khi máy chủ nhận hoàn thành, **Then** máy chủ từ chối; app báo như Phase 5 và bỏ bản hoàn thành chờ gửi, ảnh vẫn giữ trên máy 7 ngày để đối chiếu.

---

### User Story 2 - Máy chủ tính công giao cho từng đơn (Priority: P1)

Mỗi đơn hoàn thành được máy chủ tính công: phí đơn (đơn đầu tuyến của ngày hay đơn sau) cộng phí km vượt. Nhân viên thấy công của từng đơn và tổng tạm tính trong ngày; số tiền không đổi khi quản lý sửa bảng giá sau đó.

**Why this priority**: Tiền công là lý do nhân viên dùng app; quy chuẩn bắt buộc tiền do máy chủ tính và có test biên.

**Independent Test**: Bảng giá mặc định. Tuyến một ngày có đơn A (số 1) với 12 km và đơn B (số 2) với 18,4 km; B hoàn thành trước A cũng được: A công 120.000đ, B công 100.000đ + 17.000đ = 117.000đ. Quản lý đổi phí đơn sau thành 110.000đ hiệu lực từ ngày mai: A và B giữ nguyên.

**Acceptance Scenarios**:

1. **Given** tuyến của một ngày giao (theo thứ tự sắp tuyến của Phase 4, kể cả đổi thứ tự trong ngày), **Then** trong các đơn đã hoàn thành của ngày đó, đơn đứng đầu tuyến nhận mức "đơn đầu trong ngày" (mặc định 120.000đ), mọi đơn khác nhận mức "đơn sau" (mặc định 100.000đ), không phụ thuộc đơn nào hoàn thành trước.
2. **Given** số km của đơn (số đã sửa nếu có, không thì số GPS của lượt chạy), **Then** phí km = (km − km miễn phí) × tiền mỗi km khi km lớn hơn km miễn phí, ngược lại 0; tính theo mét rồi làm tròn tới đồng (18.400 m → 3,4 km vượt × 5.000đ = 17.000đ).
3. **Given** đơn không có số km (GPS không ghi được và chưa sửa), **Then** phí km bằng 0 và đơn được đánh dấu "thiếu km" cho quản lý.
4. **Given** quản lý lưu bảng giá mới có ngày hiệu lực, **Then** chỉ đơn có ngày giao từ ngày đó áp dụng giá mới; đơn đã hoàn thành giữ nguyên số tiền và mức giá đã áp dụng (lưu kèm đơn).
5. **Given** đơn đứng đầu tuyến hoàn thành sau một đơn khác (đơn khác đang tạm giữ mức "đơn đầu"), hoặc đơn đầu tuyến bị lấy lại hay hủy, **When** ca chưa chốt, **Then** máy chủ chuyển mức "đơn đầu" sang đơn đứng đầu tuyến trong các đơn đã hoàn thành và tính lại đơn kia; ca đã chốt thì không đổi và ghi chú cho quản lý.
6. **Given** sửa km sau khi hoàn thành (quản lý sửa km theo Phase 5), **When** ca chưa chốt, **Then** phí km tính lại; ca đã chốt thì giữ nguyên và ghi chú.
7. **Given** bất kỳ màn nào, **Then** không có ô nhập tiền tip và tiền tip không xuất hiện trong bất kỳ tổng nào.

---

### User Story 3 - Chốt ca cuối ngày (Priority: P1)

Cuối ngày nhân viên vào **Ca làm** (tab Khác hoặc nút trên đầu tab Đang giao), xem các đơn đã hoàn thành chưa chốt, bấm **Chốt ca**. App hiện: tiền mặt đã nhận, tiền công, tiền phải nộp.

**Why this priority**: Là cách đối soát tiền mặt chủ dự án đã chọn; không có thì tiền mặt không có chỗ ghi nhận.

**Independent Test**: Tab Đang giao đã hết đơn, ca có 3 đơn hoàn thành: tiền mặt 1.000.000đ + chuyển khoản + tiền mặt 800.000đ, công 120.000 + 100.000 + 117.000 = 337.000đ → Chốt ca hiện tiền mặt đã nhận 1.800.000đ, tiền công 337.000đ, tiền phải nộp 1.463.000đ.

**Acceptance Scenarios**:

1. **Given** màn Ca làm, **Then** hiện danh sách đơn hoàn thành chưa thuộc ca đã chốt (cả đơn ngày trước nếu có), với mỗi đơn: mã, tên khách, cách trả, tiền mặt nhận, công; và ba tổng tạm tính cập nhật ngay khi có đơn hoàn thành.
2. **Given** có ít nhất một đơn hoàn thành chưa chốt, tab Đang giao không còn đơn nào chưa hoàn thành, và mọi bản hoàn thành đã gửi lên máy chủ, **When** bấm Chốt ca và xác nhận, **Then** máy chủ tạo ca gồm đúng các đơn đó, khóa số tiền, và app hiện: Tiền mặt đã nhận, Tiền công, **Tiền phải nộp** = tiền mặt trừ tiền công.
3. **Given** tiền mặt nhỏ hơn tiền công, **Then** thay cho "Tiền phải nộp" app ghi "Công ty trả bạn" kèm số chênh lệch.
4. **Given** còn bản hoàn thành chưa gửi được (mất mạng), **Then** nút Chốt ca báo "Còn N đơn chưa gửi, cần có mạng để chốt ca" và không chốt.
5. **Given** tab Đang giao còn đơn chưa hoàn thành (chờ giao, đang giao hay đã tới), **Then** nút Chốt ca tắt và ghi "Còn N đơn đang giao, hoàn thành hết mới chốt được ca" (cuối ngày có thể phát sinh thêm đơn); máy chủ cũng từ chối chốt trong trường hợp này.
6. **Given** ca đã chốt, **Then** nhân viên xem lại được các ca đã chốt (ngày, số đơn, ba số, trạng thái Chờ đối soát / Đã đối soát).
7. **Given** chốt ca bấm hai lần hoặc gửi lại khi mạng chập chờn, **Then** chỉ tạo một ca.

---

### User Story 4 - Quản lý tick đơn và tạo phiếu đối soát (Priority: P2)

Trên trang quản lý, quản lý xem đơn hoàn thành kèm ảnh báo cáo, cách trả, ảnh chuyển khoản, tiền công; khi nhân viên nộp tiền, quản lý tick các đơn cần đối soát rồi tạo **một phiếu đối soát** cho cả nhóm đơn đó.

**Why this priority**: Khép vòng đối soát tiền mặt và chuyển khoản; số liệu doanh thu, lợi nhuận đầy đủ là Phase 7.

**Independent Test**: Nhân viên chốt ca 3 đơn (2 tiền mặt 1.800.000đ, 1 chuyển khoản), công 337.000đ → quản lý lọc đơn chưa đối soát của nhân viên, tick cả 3, tạo phiếu: phiếu ghi tiền mặt 1.800.000đ, chuyển khoản 1 đơn, tiền công 337.000đ, phải nộp 1.463.000đ; nhập thực nhận 1.463.000đ, lưu → 3 đơn có nhãn "Đã đối soát · phiếu số N", ca của nhân viên hiện "Đã đối soát".

**Acceptance Scenarios**:

1. **Given** chi tiết đơn Hoàn thành trên web, **Then** hiện ba ảnh có nhãn và ảnh thêm (bấm phóng to), cách trả, tiền mặt nhận và lý do lệch nếu có, ảnh chuyển khoản, phí đơn, phí km, tổng công, mức giá đã áp dụng, ca chứa đơn, phiếu đối soát nếu có.
2. **Given** mục Đối soát trên web, **Then** liệt kê đơn hoàn thành chưa đối soát, nhóm theo ca đã chốt (tick cả ca một lần), lọc theo nhân viên và ngày, mỗi dòng có ô tick, cách trả, tiền mặt nhận, công; có ô tick tất cả theo bộ lọc.
3. **Given** đã tick ít nhất một đơn, **Then** thanh dưới hiện tổng của các đơn đã tick: tiền mặt đã nhận, số đơn chuyển khoản và tổng tiền chuyển khoản, tiền công, tiền phải nộp (tiền mặt − công).
4. **Given** bấm **Tạo phiếu đối soát**, **Then** quản lý xác nhận đã đối chiếu chuyển khoản với sao kê, nhập số tiền mặt thực nhận (điền sẵn tiền phải nộp; số âm thì là tiền công ty trả nhân viên) và ghi chú nếu lệch; lưu tạo phiếu có số thứ tự, người tạo, giờ, danh sách đơn và các tổng; các đơn đó chuyển Đã đối soát.
5. **Given** đơn đã thuộc một phiếu, **Then** không tick được để đưa vào phiếu khác; phiếu không sửa, không xóa từ giao diện.
6. **Given** đơn chưa thuộc ca đã chốt, **Then** vẫn tick được nhưng có nhãn "Nhân viên chưa chốt ca" để quản lý cân nhắc.
7. **Given** mục Phiếu đối soát, **Then** xem lại danh sách phiếu và chi tiết từng phiếu.

---

### User Story 5 - Cài đặt bảng giá công và tài khoản nhận tiền (Priority: P2)

Quản lý vào Cài đặt, xem và sửa bảng giá công giao (phí đơn đầu ngày, phí đơn sau, km miễn phí, tiền mỗi km) với ngày hiệu lực, và thông tin tài khoản ngân hàng nhận chuyển khoản.

**Why this priority**: Cần để thay mặc định mà không sửa code; mặc định đã đủ cho US1–US3 chạy.

**Independent Test**: Lưu bảng giá phí đơn sau 110.000đ hiệu lực ngày mai → hôm nay vẫn tính 100.000đ, ngày mai tính 110.000đ; lịch sử bảng giá hiện cả hai dòng.

**Acceptance Scenarios**:

1. **Given** Cài đặt, **Then** có mục Bảng giá công giao hiện mức đang áp dụng và lịch sử các mức (ngày hiệu lực, người sửa).
2. **Given** lưu mức mới, **Then** ngày hiệu lực không được trước hôm nay; các số là tiền nguyên VND không âm (km miễn phí là số km, tối đa 1 chữ số thập phân); lưu hai mức cùng ngày hiệu lực thì mức sau thay mức trước.
3. **Given** mục Tài khoản nhận tiền, **Then** nhập ngân hàng (chọn từ danh sách ngân hàng hỗ trợ VietQR), số tài khoản, tên chủ tài khoản; xem trước một mã VietQR mẫu 10.000đ.
4. **Given** nhân viên, **Then** không xem, không sửa được Cài đặt (phân quyền ở máy chủ).

---

### Edge Cases

- Giá đơn bằng tiền cọc (đã trả đủ trước): chỉ có lựa chọn Không thu thêm, tiền mặt nhận 0.
- Khách trả bằng cả tiền mặt và chuyển khoản: ngoài phạm vi; nhân viên chọn cách chiếm phần lớn và ghi lý do, quản lý xem ghi chú.
- Tiền mặt đã nhận lớn hơn còn phải thu (khách đưa dư, không thối): ghi lý do; tiền phải nộp tính theo số thực nhận.
- Mất mạng ở bước VietQR: mã VietQR tạo trên máy từ thông tin tài khoản đã tải về, không cần mạng.
- Chụp ảnh xong app bị tắt giữa chừng: mở lại vẫn còn ảnh và lựa chọn đã nhập của đơn đó.
- Ảnh chụp chưa đủ ba loại khi mất mạng: ảnh vẫn lưu trên máy, chụp tiếp được, chưa gửi gì lên máy chủ cho tới khi Hoàn thành.
- Hai máy cùng tài khoản hoàn thành một đơn: máy chủ nhận bản đầu; bản sau bị từ chối với lý do đơn đã hoàn thành, app tải lại và thấy đơn Hoàn thành (không tạo trùng). Cùng một máy gửi lại cùng bản thì máy chủ trả bản đã có.
- Đơn hoàn thành qua nửa đêm: phí đơn vẫn tính theo ngày giao (ngày hẹn) và tuyến của ngày đó.
- Lượt chạy bị hủy rồi chạy lại: km lấy từ lượt đã Tới nơi của đơn.
- Đơn của ngày trước còn Tới nơi chưa hoàn thành: vẫn hoàn thành được, vào ca chưa chốt kế tiếp.
- Chốt ca khi không có đơn nào: nút Chốt ca tắt, ghi "Chưa có đơn hoàn thành".
- Quản lý chia thêm đơn ngay sau khi nhân viên chốt ca: đơn mới vào tab Đang giao, giao xong chốt ca mới.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Đơn có thêm trạng thái **Hoàn thành**, chỉ đạt được từ Tới nơi, do đúng nhân viên đang giữ đơn gửi lên.
- **FR-002**: Hoàn thành gồm 3–5 ảnh báo cáo, bắt buộc đủ ba loại Ảnh trước, Ảnh sau, Ảnh toàn cảnh, tối đa 2 ảnh thêm (thời điểm chụp, vị trí nếu có), và một bản thanh toán: cách trả (Tiền mặt, Chuyển khoản, Không thu thêm), tiền mặt nhận (số nguyên VND không âm), lý do khi lệch số còn phải thu, ảnh chuyển khoản khi chọn Chuyển khoản.
- **FR-003**: Còn phải thu = giá đơn − tiền cọc, không âm; tính ở máy chủ và gửi kèm đơn cho app; app chỉ dùng để hiển thị và điền sẵn.
- **FR-004**: Mã VietQR theo chuẩn VietQR của NAPAS với ngân hàng, số tài khoản trong Cài đặt, số tiền = còn phải thu, nội dung = mã đơn; tạo được khi mất mạng.
- **FR-005**: Máy chủ tính công mỗi đơn hoàn thành: phí đơn (đơn đứng đầu theo thứ tự sắp tuyến trong các đơn đã hoàn thành của ngày giao đó, theo nhân viên, hay đơn sau) + phí km vượt; lưu phí đơn, phí km, tổng công, km dùng để tính và bảng giá áp dụng vào đơn.
- **FR-006**: Bảng giá công gồm phí đơn đầu ngày, phí đơn sau, km miễn phí, tiền mỗi km, ngày hiệu lực; mặc định 120.000đ, 100.000đ, 15 km, 5.000đ/km hiệu lực từ ngày triển khai; đơn dùng mức có ngày hiệu lực gần nhất không sau ngày giao của đơn.
- **FR-007**: Đơn chưa vào ca đã chốt được tính lại công khi đơn được hưởng mức "đơn đầu" thay đổi (đơn đầu tuyến hoàn thành muộn hơn, bị lấy lại hay hủy) hoặc khi km bị sửa; đơn trong ca đã chốt không đổi, thay đổi được ghi chú cho quản lý.
- **FR-008**: Không có tiền tip ở bất kỳ màn hình, dữ liệu hay tổng nào.
- **FR-009**: Ca làm: nhân viên chốt ca gồm mọi đơn hoàn thành của mình chưa thuộc ca nào; chỉ chốt được khi có ít nhất 1 đơn như vậy, tab Đang giao không còn đơn chưa hoàn thành, có mạng và không còn bản hoàn thành chờ gửi (máy chủ kiểm lại điều kiện); máy chủ lưu tiền mặt đã nhận, tiền công, tiền phải nộp (có thể âm) và khóa các đơn đó; gửi lặp không tạo ca thứ hai.
- **FR-010**: Màn Ca làm trên app hiện đơn chưa chốt và ba tổng do máy chủ tính; đơn hoàn thành còn chờ gửi được liệt kê với nhãn "Chưa gửi, công tính sau khi gửi" và không cộng vào tổng (app không tự tính tiền); lịch sử ca đã chốt với trạng thái.
- **FR-011**: Quản lý xem đơn Hoàn thành với ảnh, thanh toán, công; lọc trạng thái Hoàn thành và trạng thái đối soát; trong mục Đối soát, đơn chờ được nhóm theo ca đã chốt (nhân viên, giờ chốt, tiền ca phải nộp, chọn cả ca một lần), đơn chưa vào ca ở nhóm riêng. (Chủ dự án chốt 2026-11-12: bỏ tab Ca làm riêng.)
- **FR-012**: Quản lý tick các đơn hoàn thành chưa đối soát và tạo một phiếu đối soát: phiếu có số thứ tự, người tạo, giờ, danh sách đơn, tổng tiền mặt, tổng chuyển khoản, tổng công, tiền phải nộp, số tiền mặt thực nhận, ghi chú; mỗi đơn thuộc tối đa một phiếu; phiếu không sửa, không xóa; ca chuyển Đã đối soát khi mọi đơn của ca đã thuộc phiếu.
- **FR-013**: Cài đặt có bảng giá công (có lịch sử) và tài khoản nhận tiền (ngân hàng, số tài khoản, tên chủ tài khoản); chỉ quản lý xem và sửa.
- **FR-014**: Chịu mất mạng như Phase 5: ảnh và bản hoàn thành lưu trên máy, tự gửi khi có mạng, mỗi bản có mã riêng để không tạo trùng, thẻ ghi "Chưa đồng bộ" khi còn chờ gửi.
- **FR-015**: Tiền lưu bằng số nguyên VND; mọi phép tính tiền có test biên (đúng 15 km, 15,001 km, 0 km, thiếu km, giá bằng cọc, đơn đầu tuyến hoàn thành sau đơn khác, đơn đầu tuyến bị hủy, đổi bảng giá đúng ngày hiệu lực, phiếu đối soát có tiền phải nộp âm).
- **FR-016**: Ảnh báo cáo và ảnh chuyển khoản lưu 12 tháng rồi xóa (đề xuất, giống ảnh tới nơi của Phase 5); chỉ quản lý và nhân viên giữ đơn xem được.

### Key Entities

- **Hoàn thành đơn**: thuộc một đơn; giờ hoàn thành, ảnh báo cáo, cách trả, tiền mặt nhận, lý do lệch, ảnh chuyển khoản, phiếu đối soát (nếu đã đối soát); mã bản ghi từ máy để không tạo trùng.
- **Ảnh báo cáo**: thuộc một hoàn thành; loại (Trước, Sau, Toàn cảnh, Thêm), thời điểm chụp, vị trí (nếu có).
- **Công đơn**: thuộc một đơn hoàn thành; phí đơn, loại (đơn đầu ngày / đơn sau), km tính, phí km, tổng, bảng giá áp dụng, ghi chú thay đổi.
- **Bảng giá công**: phí đơn đầu ngày, phí đơn sau, km miễn phí, tiền mỗi km, ngày hiệu lực, người sửa.
- **Ca làm**: thuộc một nhân viên; giờ chốt, danh sách đơn, tiền mặt đã nhận, tiền công, tiền phải nộp; trạng thái Chờ đối soát / Đã đối soát (suy ra từ phiếu của các đơn).
- **Phiếu đối soát**: số thứ tự, người tạo, giờ, các đơn, tổng tiền mặt, tổng chuyển khoản, tổng công, tiền phải nộp, tiền mặt thực nhận, ghi chú.
- **Tài khoản nhận tiền**: ngân hàng, số tài khoản, tên chủ tài khoản (thuộc cài đặt công ty).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Một đơn đi trọn từ Tạo đơn tới Hoàn thành, vào ca đã chốt và phiếu đối soát mà không cần ghi chép ngoài hệ thống (mục tiêu thành công của master-plan).
- **SC-002**: Từ lúc có đủ 3 ảnh tới lúc đơn Hoàn thành mất dưới 30 giây khi trả tiền mặt (đo trên máy ảo, có mạng).
- **SC-003**: 100% các trường hợp biên tiền ở FR-015 có test và đạt; công của mọi đơn trong test khớp với tính tay.
- **SC-004**: Đổi bảng giá không làm thay đổi số tiền của bất kỳ đơn đã hoàn thành nào (kiểm bằng test).
- **SC-005**: Hoàn thành đơn lúc mất mạng rồi có mạng lại: máy chủ có đúng 1 bản hoàn thành và ảnh trong vòng 30 giây sau khi có mạng.
- **SC-006**: Chốt ca hiện ba số đúng với tổng các đơn trong ca, kể cả trường hợp tiền mặt nhỏ hơn tiền công.

## Assumptions

- "Còn phải thu" lấy giá đơn và tiền cọc đã có từ Phase 2; không có phụ thu hay giảm giá ở phase này.
- Không tách giá "giao" và "sắp xếp bài trí" (quyết định câu 4); mọi đơn hoàn thành đều tính cùng một quy tắc công.
- Chốt ca rồi mà phát sinh thêm đơn trong ngày thì giao xong chốt thêm một ca nữa; mỗi ca gồm các đơn chưa chốt lúc bấm.
- "Đơn đầu trong ngày" xét theo ngày giao (ngày hẹn của đơn) và thứ tự sắp tuyến của từng nhân viên, không phụ thuộc ca hay giờ hoàn thành.
- Phiếu đối soát do quản lý tạo khi nhân viên nộp tiền; nhân viên không tạo phiếu.
- Không có thanh toán tự động hay cổng thanh toán; đối soát chuyển khoản do quản lý đối chiếu sao kê (ngoài phạm vi theo master-plan mục 1).
- Danh sách ngân hàng VietQR là danh sách tĩnh trong app (mã BIN của NAPAS), cập nhật cùng bản cài.
- Thông tin công ty và tài khoản ngân hàng là dữ liệu giả, nằm trong cấu hình, không trong code.
- Doanh thu, chi phí, lợi nhuận và báo cáo tổng hợp là Phase 7; phase này chỉ ghi nhận số liệu ở mức đơn và ca.
- Sửa thanh toán hay hoàn tác hoàn thành sau khi máy chủ nhận nằm ngoài phạm vi; quản lý ghi chú khi nhận tiền.
