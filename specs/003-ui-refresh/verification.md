# Verification: Đợt 1 - Màn mở đầu

- RED: `flutter test test/intro` trong `packages/core` — exit 1, chưa có code.
- GREEN: core 71, admin 11, mobile 19, analyze không có error hay warning.
- Chrome, bản release, viewport 390x844: xe vào giữa, nút hiện, form bật lên, đăng nhập thật với backend Docker, xe sang phải kèm vệt gió, lộ màn chính.
- Android, `Pixel_6`, khởi động lạnh, xác nhận đúng app trước mỗi thao tác: màn mở đầu, form, bàn phím, đăng nhập thật vào màn chính, không có crash.
- Sửa khi soi: vạch bánh xe chỉ hiện lúc chạy; thanh trạng thái Android có lớp phủ tối, đã đặt trong suốt.
- Chủ dự án đã duyệt hoạt ảnh và icon bằng mắt (T009, SC-003).

## Vòng duyệt 1

- RED rồi GREEN: `packages/core/test/intro` đỏ khi chưa có `paper_tear.dart`, core 84 test pass, `make check` đạt.
- Chrome 390x844: đường rách răng cưa có viền giấy, mảnh rời đi so le, lộ màn chính (`screens/tear-early.png`, `screens/tear-late.png`, chụp trên bản web trước khi trang quản lý bỏ hoạt ảnh).
- Android `Pixel_6`: icon mới hiện đúng ở ngăn ứng dụng và màn chờ hệ thống, đăng nhập `0900000002` vào màn giao hàng, không có crash. Chưa chụp được khung hình xé trên Android.
- Icon iOS đã bỏ kênh alpha, chưa build thử vì máy chưa có Xcode.

## Vòng duyệt 2: trang quản lý bỏ hoạt ảnh

- RED rồi GREEN: admin 19, core 85 test pass, `make check` đạt.
- Chrome 1440x900: màn hai cột, đăng nhập thật vào thẳng màn chính, đăng xuất về lại màn đăng nhập, không có lỗi console.
- Chrome 390x844: thương hiệu nằm trên form (`screens/web-admin-login-390.png`).

## Vòng duyệt 3: cột trái trang quản lý

- RED rồi GREEN: admin 20 test pass, `make check` đạt.
- Chrome 1440x900 và 1000x600: cột trái là màn mở đầu đứng yên, không có nút. Chrome 390x844: thanh tên một dòng trên form.
- Đăng nhập và đăng xuất thật trên Chrome 1440x900.
