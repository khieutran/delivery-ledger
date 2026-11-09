# Research: Phase 4 tuyến giao trong ngày

## R1. Mở chỉ đường không tốn phí

- **Decision**: Dùng Google Maps URLs: `https://www.google.com/maps/dir/?api=1&origin=<địa chỉ>&destination=<địa chỉ>&waypoints=<a>|<b>&travelmode=two-wheeler`, mở bằng `url_launcher` (đã có trong app) với chế độ ứng dụng ngoài. Máy có app Google Maps thì mở app, không có thì mở trình duyệt.
- **Rationale**: Maps URLs không cần khóa API và không tính phí (spec SC-006). `two-wheeler` cho tuyến xe máy, hợp với nhân viên ở Việt Nam; Maps tự rơi về chế độ khác nếu khu vực không hỗ trợ.
- **Alternatives**: Routes API hoặc Directions API của Google (cần thẻ thanh toán, chủ dự án không chọn). OSRM, OpenRouteService (miễn phí nhưng phải tự gọi và dữ liệu Việt Nam kém hơn; để dành khi cần tính đường thật).

## R2. Số điểm một lần mở

- **Decision**: Mỗi phần của "Xem cả tuyến" gồm điểm đi, tối đa 8 điểm dừng và điểm đến (10 điểm). Phần sau bắt đầu từ điểm đến của phần trước.
- **Rationale**: Tài liệu Maps URLs cho tối đa 9 điểm dừng khi mở trong app, nhưng chỉ 3 khi mở trên trình duyệt di động. Chọn 8 để chừa biên an toàn trong app; khi không có app Google Maps thì chia phần 3 điểm dừng.
- **Alternatives**: Một đường link dài tất cả điểm (Maps cắt bớt điểm, nhân viên không biết).

## R3. Địa chỉ đưa vào bản đồ

- **Decision**: Chuỗi `<địa chỉ>, <quận/huyện>, TP. Hồ Chí Minh` cho đơn; địa chỉ công ty dùng nguyên văn quản lý nhập. Không đổi sang tọa độ.
- **Rationale**: Không có dịch vụ đổi địa chỉ ra tọa độ (tốn phí). Thêm quận/huyện và thành phố giúp Maps tìm đúng hơn. Hai đơn có chuỗi địa chỉ giống nhau (bỏ dấu cách thừa, không phân biệt hoa thường) thì chặng ghi "Cùng địa chỉ".
- **Alternatives**: Lưu tọa độ khi nhập đơn (cần dịch vụ đổi địa chỉ, để Phase 5 khi có vị trí thật).

## R4. Trạng thái "Cần chốt lại" tính ra, không lưu sự kiện riêng

- **Decision**: Bảng `routes` lưu thứ tự đơn đã chốt và thời điểm chốt. Khi đọc tuyến, máy chủ so với đơn đang giữ trong ngày: có đơn mới, có đơn rời đi, hoặc có lịch sử `DETAILS_CHANGED` của đơn trong tuyến sau thời điểm chốt thì trạng thái là Cần chốt lại kèm lý do. Chưa có dòng trong `routes` thì Chưa chốt.
- **Rationale**: Không phải sửa các chỗ chia, hủy, đổi giờ, từ chối của Phase 3 để báo cho tuyến; module tuyến chỉ đọc. Lý do lấy thẳng từ dữ liệu nên luôn khớp.
- **Alternatives**: Mỗi thao tác của Phase 3 gọi sang module tuyến để đánh dấu (phụ thuộc chéo giữa module, dễ sót một đường).

## R5. Cảnh báo sát giờ dùng chung cho hai ứng dụng

- **Decision**: Hàm thuần `routeLegs(stops, nearMinutes)` trong `packages/core/lib/src/routes/` trả các chặng kèm khoảng cách phút và loại cảnh báo (`near`, `outOfOrder`, `sameAddress`, không có). Trang quản lý và app nhân viên cùng gọi; app gọi lại ngay khi nhân viên kéo đổi thứ tự.
- **Rationale**: Hai ứng dụng hiện cảnh báo giống hệt nhau (spec FR-011); app cần tính lại tức thì khi kéo mà không gọi máy chủ.
- **Alternatives**: Máy chủ trả sẵn cảnh báo (app vẫn phải tính lại khi kéo, thành hai bản logic).

## R6. Kéo đổi thứ tự

- **Decision**: `ReorderableListView` có sẵn của Flutter, kèm hai nút Lên, Xuống trên mỗi đơn cho trình đọc màn hình và người khó kéo.
- **Rationale**: Không thêm thư viện; đạt FR-014.

## R7. Test backend treo khi mở kết nối DB test

- **Decision**: Mọi kết nối DB trong test tạo qua một hàm chung `testPool()` (`backend/test/support/db.ts`) đặt `connectionTimeoutMillis: 10000`; `make test-backend` chờ tới khi `SELECT 1` qua cổng của máy thành công (không chỉ chờ container báo khỏe) rồi mới migrate và chạy Jest; Jest bật thử lại một lần cho test e2e. Đã thử: `pg` 8.23.1 bỏ qua `connect_timeout` trong chuỗi kết nối và trong `pg.defaults`, chỉ nhận `connectionTimeoutMillis` truyền khi tạo kết nối.
- **Rationale**: Ngày 2026-11-09 Jest hai lần đứng 16 phút và 186 giây vì một kết nối mở đúng lúc container test vừa dựng, trong khi kết nối mới ngay sau đó vẫn vào được. `pg` mặc định chờ vô hạn nên không tự báo lỗi.
