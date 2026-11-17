# Plan tổng: Sổ Giao Hàng

Trạng thái: **đã chốt hướng, chi tiết chốt theo từng phase** | Cập nhật: 06/11/2026

## 1. Mục tiêu

Đây là sản phẩm tự phát triển để tìm hiểu một app giao hàng thực tế vận hành ra sao, làm chỉn chu chứ không phải demo. Biến app ghi đơn cá nhân thành hệ thống vận hành giao hàng cho một công ty: quản lý chia đơn và theo dõi tài chính, nhân viên nhận đơn và giao hàng trên điện thoại, mọi thu chi được ghi nhận tự động.

**Thành công nghĩa là:** một đơn đi trọn từ lúc quản lý tạo đến lúc thu tiền và tính công mà không cần ghi chép ngoài hệ thống, và quản lý thấy đúng doanh thu, chi phí, lợi nhuận trong ngày.

**Quy mô hiện tại:** 1 quản lý, 1 nhân viên giao, toàn bộ dữ liệu là dữ liệu giả.

**Ngoài phạm vi:** khách hàng tự đặt đơn, ví điện tử hoặc cổng thanh toán tự đối soát, tính lương và thuế đầy đủ, nhiều công ty trên cùng hệ thống.

## 2. Vai trò

| Vai trò | Dùng trên | Việc chính |
|---|---|---|
| Quản lý (admin) | Web trên máy tính | Tạo và chia đơn, xem số liệu, duyệt lịch, quản lý gói, giá, thông báo |
| Nhân viên giao | App Android, iOS | Nhận đơn, gọi khách, sắp tuyến, giao, chụp ảnh, thu tiền, đăng ký lịch |

## 3. Luồng chính của một đơn

| Bước | Trạng thái đơn | Ai làm | Việc xảy ra |
|---|---|---|---|
| 1 | Mới | Quản lý | Tạo đơn, dán tin nhắn Zalo hoặc Excel để điền nhanh |
| 2 | Đã chia | Quản lý | Chia cho nhân viên, app nhân viên nhận thông báo |
| 3 | Đã liên hệ | Nhân viên | Xem đơn, gói, ghi chú; bấm đã gọi hoặc chưa gọi được |
| 4 | Đã chốt tuyến | Nhân viên | Xem bản đồ, sắp thứ tự, xem thời gian dự kiến, chốt |
| 5 | Đang đi | Nhân viên | Đúng ngày, bấm Xuất phát, mở chỉ đường |
| 6 | Đã tới | Nhân viên | Bấm Tới nơi, km tự điền, chụp ảnh có vị trí |
| 7 | Đã sắp xếp | Nhân viên | Chụp ảnh báo cáo sau khi bày trí |
| 8 | Đã thanh toán | Nhân viên | Tiền mặt: xác nhận. Chuyển khoản: hiện VietQR, chụp màn hình |
| 9 | Hoàn thành | Hệ thống | Tính tiền đơn theo gói và km, cộng vào thu nhập và báo cáo |

Nhánh phụ: đơn có thể bị hủy hoặc chia lại trước bước 5. Nếu sắp trễ hoặc quá giờ hẹn, app báo bằng thông báo, âm thanh riêng hoặc đọc số phút còn lại.

## 4. Quyết định kỹ thuật

| Hạng mục | Lựa chọn | Lý do |
|---|---|---|
| Backend | Chủ dự án chốt: thư mục `backend/` riêng, NestJS (TypeScript), PostgreSQL, Docker Compose, sau này chạy trên VM tự quản lý | Tự chủ hạ tầng, chạy giống nhau trên máy và VM; số liệu tài chính cần truy vấn quan hệ |
| Thông báo đẩy | Firebase Cloud Messaging, backend gửi | Cách chuẩn để đẩy tới Android và iOS |
| Trang quản lý | Flutter Web, cùng repo | Dùng lại Dart, model và bộ đọc tin nhắn. Cần tạo lại phần web đã xóa |
| Cấu trúc code | Monorepo: `apps/mobile`, `apps/admin`, `packages/core`, `backend/` | Hai ứng dụng chia sẻ logic, migration nằm cùng code |
| Bản đồ | Google Routes API gọi qua backend; chỉ đường mở app Google Maps | Có sắp điểm dừng và dự báo thời gian. Chỉ đường trong app rất tốn chi phí |
| Lưu ngoại tuyến | Giữ cơ sở dữ liệu cục bộ làm bộ đệm và hàng đợi đồng bộ | Đáp ứng nguyên tắc V |
| VietQR | Tự tạo mã theo chuẩn VietQR, số tiền lấy từ đơn | Không phụ thuộc đối tác; xác nhận bằng ảnh chụp, quản lý đối soát |
| Flutter | Nâng từ 3.24.5 lên bản ổn định mới ở Phase 0 | Thư viện mới có thể không còn hỗ trợ bản cũ |

**Lưu ý về sắp tuyến:** thuật toán đường ngắn nhất của các hãng bản đồ không biết giờ cúng. Tuyến ngắn nhất có thể làm trễ giờ hẹn, nên hệ thống phải ưu tiên giờ hẹn và cảnh báo khi không kịp, đường ngắn nhất chỉ là tiêu chí phụ.

## 5. Các phase

Mỗi phase là một vòng `specify -> plan -> tasks (TDD) -> analyze -> implement`, nằm trong `specs/`.

| Phase | Nội dung | Kết quả dùng được | Phụ thuộc |
|---|---|---|---|
| 0 | Nền tảng: nâng Flutter, monorepo, backend, CI, môi trường, thiết kế dữ liệu lõi | Hai ứng dụng trống chạy được, CI chạy test | - |
| 1 | Đăng nhập, vai trò, hồ sơ nhân viên | Quản lý tạo tài khoản, nhân viên đăng nhập, phân quyền đúng | 0 |
| 2 | Gói, bảng giá, tạo đơn, chuyển bộ đọc tin nhắn, nhập đơn từ Excel, danh sách đơn lọc theo quận/huyện | Quản lý tạo đơn trên web bằng nhập tay, dán tin nhắn hoặc file Excel, lọc đơn theo quận/huyện | 1 |
| 3 | Chia đơn từ danh sách đã lọc, thông báo đẩy, xem đơn, đã gọi/chưa gọi | Đơn tới đúng nhân viên kèm thông báo | 2 |
| 4 | Bản đồ, sắp tuyến, thời gian dự kiến, chốt tuyến | Nhân viên chốt được tuyến trong ngày | 3 |
| 5 | Xuất phát, chỉ đường, tới nơi, km, ảnh có vị trí, cảnh báo trễ | Chạy được một chuyến giao thật | 4 |
| 6 | Ảnh báo cáo, tiền mặt, VietQR, hoàn thành, tính tiền | Một đơn đi trọn luồng, ra đúng số tiền | 5 |
| 7 | Bảng quản lý: đơn, nhân viên, doanh thu, chi phí, lợi nhuận, chi phí mua hàng | Quản lý xem số liệu trong ngày | 6 |
| 8 | Lịch làm việc, đăng ký theo tuần (xong) | Nhân viên đăng ký, quản lý xem và chia đơn theo lịch | 1 |
| 9 | Thông tin gói, mẫu bày trí, công ty, thông báo công ty (xong) | Nhân viên tra cứu được | 2 |
| 10 | Hoàn thiện: đưa backend lên VM, sao lưu, bảo mật, cài app lên máy thật | Hệ thống chạy trên VM, dùng được ngoài đường | tất cả |

Phase 9 làm ở `specs/013-company-info`: nguồn hàng hóa của đơn chuyển từ mẫu bày trí sang hàng chuẩn của gói (bỏ bảng `template_items`), đơn lưu bản chụp hàng chuẩn để so sánh thêm/bớt/đổi; mẫu chỉ còn ảnh và các bước; thêm thông báo công ty có thông báo đẩy, tra cứu gói, mẫu, công ty trên app nhân viên (xem được khi mất mạng).

Phase 8 làm ở `specs/014-work-schedule`: nhân viên đăng ký ca sáng/chiều theo tuần trên app (khóa từng ngày lúc 12:00 hôm trước, xem được khi mất mạng); quản lý xem, sửa, điền nhanh trên trang quản lý; máy chủ chặn chia đơn, chia lại, đổi giờ đơn khi lệch lịch; nhắc đăng ký 08:00 Chủ nhật và báo nhân viên khi quản lý sửa lịch.

Sau Phase 6, `specs/012-courier-income` thêm tab Thu nhập cho nhân viên (công theo ngày và tháng, chốt ca) và chia tab Giao hàng thành hai mục Đang giao / Đã giao; màn Ca làm riêng bị bỏ.

Phase 8 và 9 không chặn luồng chính, có thể đổi thứ tự. Mốc quan trọng là hết Phase 6: lúc đó chạy thử được một ngày giao thật.

## 6. Dùng lại từ code hiện tại

| Phần | Cách xử lý |
|---|---|
| `OrderTextParser` | Giữ, chuyển vào `packages/core`, viết test và sửa lỗi "2h chiều" ở Phase 2 |
| `FeeCalculator` | Chuyển quy tắc sang server dưới dạng bảng giá cấu hình được |
| Màn hình, ViewModel | Thiết kế lại theo luồng mới, dùng lại khi phù hợp |
| Hive, các repository | Thay bằng tầng dữ liệu mới. Không chuyển dữ liệu cũ, trừ khi chủ dự án yêu cầu |

## 7. Rủi ro

| Rủi ro | Hướng xử lý |
|---|---|
| Theo dõi vị trí nền hao pin và bị kho ứng dụng soi kỹ | Chỉ bật khi đang chạy đơn; thử sớm ở Phase 5 trên máy thật |
| Chi phí bản đồ tăng theo số đơn | Gọi qua server, có bộ nhớ đệm và hạn mức, theo dõi từ Phase 4 |
| Ảnh chuyển khoản có thể giả | Quản lý đối soát với sao kê; đơn chưa đối soát được đánh dấu riêng |
| Km tự động lệch thực tế gây tranh cãi tiền | Chốt quy tắc ở mục 8, lưu số gốc và mọi lần sửa |
| Tự vận hành VM: sao lưu, HTTPS, cập nhật bảo mật | Làm trong Phase 10 trước khi mở ra Internet |
| Bản cài thật của app nhân viên đang cho dùng `http` (tạm, từ feature 010, để thử với máy chủ trong mạng nhà) | Phase 10, trước khi phát hành: xóa `apps/mobile/android/app/src/release/AndroidManifest.xml` và dòng `usesCleartextTraffic` trong `src/profile/AndroidManifest.xml`, chỉ dùng `https` |
| Chi phí Google Maps | Đặt hạn mức ngay từ Phase 4; quy mô hiện tại rất nhỏ |
| Nếu sau này dùng dữ liệu thật | Phải rà soát quy định bảo vệ dữ liệu cá nhân trước khi chuyển |

## 8. Câu hỏi cần chủ dự án chốt

Đã chốt: backend riêng trên VM, quy mô 1 quản lý và 1 nhân viên, dữ liệu giả, sản phẩm tự phát triển. Các câu dưới đây chốt ở phase tương ứng.

4. Phase 6 (đã chốt 2026-11-11): giữ quy tắc cũ, đơn đầu tuyến trong ngày 120.000đ, đơn sau 100.000đ, 15 km đầu miễn phí, quá thì 5.000đ/km; quản lý đổi được trong Cài đặt với ngày hiệu lực. Không tính tip.
5. Phase 5: km tính từ đâu tới đâu (từ công ty, nhà nhân viên, hay điểm trước), theo GPS thực tế hay theo đường dự kiến, và nhân viên có được sửa không.
6. Phase 7: doanh thu tính theo tổng đơn hay tiền thực thu; chi phí gồm những khoản nào; ai nhập chi phí mua hàng.
7. Phase 6 (đã chốt 2026-11-11): nhân viên chốt ca cuối ngày, app hiện tiền mặt đã nhận, tiền công, tiền phải nộp (tiền mặt − công); quản lý tick các đơn rồi tạo một phiếu đối soát.
8. Phase 5: cảnh báo trễ bắt đầu trước giờ hẹn bao nhiêu phút.
