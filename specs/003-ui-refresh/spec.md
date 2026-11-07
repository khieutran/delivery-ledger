# Feature Specification: Làm mới giao diện theo thiết kế của chủ dự án

**Feature Branch**: `003-ui-refresh`

**Created**: 2026-11-07

**Status**: Đợt 1 đang làm

**Input**: Chủ dự án gửi thiết kế StartApp, OrderScreen, danh sách đơn, chi tiết đơn, thêm đơn, yêu cầu lấy ý tưởng và làm cho đẹp, tương thích, đúng chuẩn, không giữ y chang.

## Đợt 1: Màn mở đầu (P1)

Giữ gu của màn StartApp: nền xanh gradient, chữ serif cao mảnh xếp ba dòng, xe nét đen, dòng bản quyền. Đổi tên thành SỔ GIAO HÀNG.

**Acceptance Scenarios**:

1. **Given** chưa đăng nhập, **When** mở ứng dụng, **Then** xe chạy từ trái vào giữa màn hình rồi nút Đăng nhập hiện ra.
2. **Given** nút đã hiện, **When** bấm Đăng nhập, **Then** form đăng nhập bật lên. Điện thoại là tấm trượt từ dưới, màn rộng là thẻ ở giữa.
3. **Given** form đang mở, **When** bấm ra ngoài hoặc phím Back, **Then** form đóng lại.
4. **Given** form đang mở, **When** đăng nhập thành công, **Then** form đóng, xe chạy từ giữa sang phải ra khỏi màn hình, màn hình bị xé theo đường răng cưa ở giữa thành nhiều mảnh so le, mảnh trên bay lên, mảnh dưới bay xuống lần lượt, lộ màn chính.
5. **Given** đang có phiên đăng nhập, **When** mở ứng dụng, **Then** xe chạy vào rồi chạy ra và mở màn chính, không hiện nút.
6. **Given** phiên hết hạn hoặc đăng xuất, **When** đang ở bất kỳ màn nào, **Then** về màn mở đầu; phiên hết hạn thì form tự mở kèm lời giải thích.
7. **Given** còn mật khẩu tạm, **When** đăng nhập thành công, **Then** hoạt ảnh mở ra màn đổi mật khẩu.
8. **Given** hệ thống tắt hoạt ảnh, **When** mở ứng dụng, **Then** bỏ qua chuyển động, nội dung và chức năng vẫn đủ.

### Requirements

- **FR-001**: Màn mở đầu và hoạt ảnh chỉ dùng cho app nhân viên. Trang quản lý không có hoạt ảnh, dùng màn đăng nhập hai cột theo bản so sánh ban đầu. Cột trái là màn mở đầu đứng yên, gồm tên, xe và dòng bản quyền. Hai bên dùng chung form đăng nhập.
- **FR-002**: Không đổi logic đăng nhập, phiên, phân quyền của Phase 1.
- **FR-003**: Trong lúc hoạt ảnh chạy, người dùng không bấm nhầm vào màn chính.
- **FR-004**: Không tràn ở màn nhỏ và chữ phóng to 1,5 lần; bàn phím không che form.
- **FR-005**: Không có tên, logo công ty nào. Font đóng gói kèm app theo giấy phép mở.

### Success Criteria

- **SC-001**: Từ lúc mở tới lúc thấy nút Đăng nhập dưới 2,5 giây.
- **SC-002**: Từ lúc đăng nhập xong tới lúc vào màn chính dưới 2,5 giây.
- **SC-003**: Hoạt ảnh mượt trên máy thật, chủ dự án duyệt bằng mắt.

## Đợt 2: Các màn nghiệp vụ (P2)

Danh sách đơn, chi tiết đơn, thêm đơn. Chỉ chốt spec sau khi chủ dự án duyệt đợt 1.

## Assumptions

- "Từng mảnh" là nhiều mảnh so le giống xé giấy, theo góp ý của chủ dự án ở vòng duyệt.
- Dòng bản quyền theo chủ dự án: `© 2026 - kiotrandev`.
- Theo `docs/structure-standard.md`, phần dùng chung đặt trong `packages/core`, màn đăng nhập riêng của trang quản lý đặt trong `apps/admin/lib/features/auth`.
- Các màn nghiệp vụ của đợt 2 không đồng bộ sang trang quản lý.
