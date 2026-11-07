<!--
Sync Impact Report
Version: 2.0.0 -> 2.1.0
Nguyên tắc: thêm IX (cấu trúc theo chuẩn trong docs/structure-standard.md)
Template: tasks-template.md đã sửa để test là bắt buộc; plan-template.md lấy cổng kiểm tra từ file này; spec-template.md không nhắc tới quy chuẩn
TODO: không có
-->
# Sổ Giao Hàng Constitution

Bộ quy chuẩn này áp dụng cho mọi phase trong `docs/master-plan.md`. Khi tài liệu khác mâu thuẫn, bộ quy chuẩn này được ưu tiên.

## Core Principles

### I. Đặc tả trước, code sau (NON-NEGOTIABLE)
Mỗi phase đi đúng thứ tự: `specify` -> `clarify` (nếu còn chỗ mơ hồ) -> `plan` -> `tasks` -> `analyze` -> `implement`. Không viết code sản phẩm trước khi `analyze` không còn vấn đề CRITICAL và chủ dự án đã duyệt. Mỗi phase nằm trên một nhánh riêng.

### II. Test trước (NON-NEGOTIABLE)
Mọi hành vi mới đi theo Red-Green-Refactor. Trong `tasks.md`, task viết test đứng trước task triển khai và test phải được thấy fail trước khi viết code. Sửa lỗi phải kèm test tái hiện lỗi đó.

### III. Tiền do server tính
Phí giao, phí km, doanh thu, chi phí và lợi nhuận được tính ở server, không tính ở client. Bảng giá có hiệu lực theo thời gian. Đơn đã hoàn thành lưu lại số tiền và mức giá áp dụng, nên đổi bảng giá không làm thay đổi đơn cũ. Mọi logic tiền phải có test cho các trường hợp biên. Tiền lưu bằng số nguyên VND.

### IV. Phân quyền ở backend
Không tin client. Mọi API đều kiểm tra đăng nhập và vai trò ở backend, mặc định từ chối, và có test cho từng vai trò. Nhân viên chỉ thấy đơn được chia cho mình và thu nhập của mình. Số liệu tài chính chỉ dành cho quản lý.

### V. Chịu được mất mạng
Nhân viên làm việc ngoài đường. Các thao tác giao hàng, chụp ảnh và thanh toán phải lưu được trên máy khi mất mạng, tự đồng bộ khi có mạng, không tạo trùng, và luôn hiện rõ trạng thái chưa đồng bộ.

### VI. Trung tính thương hiệu, không lộ bí mật
Tên, logo và dữ liệu của bất kỳ công ty nào không nằm trong code; thông tin công ty là dữ liệu cấu hình. Khóa API, khóa ký và dữ liệu khách thật không vào git. Dữ liệu test dùng thông tin giả. Khóa của dịch vụ trả phí chỉ nằm ở backend.

### VII. Riêng tư vị trí
Chỉ thu vị trí trong lúc nhân viên đang chạy đơn, có thông báo rõ và có sự đồng ý. Không theo dõi ngoài ca. Dữ liệu vị trí và ảnh có thời hạn lưu giữ được định nghĩa trong spec của phase liên quan.

### VIII. Đơn giản, làm theo lát dọc
Mỗi phase giao được một luồng chạy thật từ giao diện đến dữ liệu. Không làm trước tính năng chưa có trong phase. Thêm thư viện hoặc dịch vụ phải nêu lý do trong `plan.md`.

### IX. Cấu trúc nhất quán
Mọi code mới theo `docs/structure-standard.md`. Bước `plan` phải ghi rõ file mới nằm ở đâu và kiểm tra theo chuẩn đó. Ngoại lệ phải ghi lý do trong `plan.md`. Muốn đổi cách tổ chức thì sửa chuẩn trước, không làm khác đi trong code.

## Ràng buộc kỹ thuật

- Ứng dụng: Flutter cho app nhân viên (Android, iOS) và trang quản lý (web), chia sẻ code qua package dùng chung.
- Backend: nằm trong `backend/`, chạy bằng Docker Compose để giống nhau trên máy và trên VM tự quản lý.
- Giao diện: tiếng Việt, định dạng `dd/mm/yyyy`, VND, hỗ trợ màn hình nhỏ và dùng được bằng một tay trên app nhân viên.
- Múi giờ nghiệp vụ: `Asia/Ho_Chi_Minh`. Thời gian lưu UTC, ngày làm việc tính theo múi giờ nghiệp vụ.
- Thay đổi cơ sở dữ liệu phải qua migration có trong git.
- Các lựa chọn cụ thể (backend, bản đồ) được ghi ở `docs/master-plan.md`.

## Quy trình và cổng chất lượng

Một phase chỉ được coi là xong khi đủ các điều kiện sau:

1. `flutter analyze` không có error và không có warning mới.
2. Toàn bộ test pass, gồm test phân quyền và test tiền nếu phase có liên quan.
3. Mọi tiêu chí chấp nhận trong `spec.md` đã được kiểm chứng, luồng giao diện đã chạy trên thiết bị thật hoặc máy ảo.
4. Tài liệu được cập nhật và không còn đoạn mô tả sai với code. Code mới đúng theo `docs/structure-standard.md`.
5. Chủ dự án duyệt rồi mới gộp vào `main`.

## Governance

Sửa bộ quy chuẩn phải có chủ dự án đồng ý và tăng phiên bản: MAJOR khi bỏ hoặc đổi nghĩa nguyên tắc, MINOR khi thêm nguyên tắc, PATCH khi sửa câu chữ. Bước `plan` phải kiểm tra tuân thủ. Ngoại lệ phải ghi lý do trong mục Complexity Tracking của `plan.md`.

**Version**: 2.1.0 | **Ratified**: 2026-11-06 | **Last Amended**: 2026-11-07
