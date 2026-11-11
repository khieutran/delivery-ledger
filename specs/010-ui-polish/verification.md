# Verification: Tối ưu cảm giác dùng app nhân viên

## US5 - Bản cài thật (2026-11-11)

| Kiểm tra | Kết quả |
|---|---|
| `make apk HOST=10.0.2.2` | Build được, `~/Downloads/so-giao-hang.apk` 52 MB (bản gỡ lỗi 148 MB), dưới 74 MB (SC-004) |
| Cài đè lên bản gỡ lỗi trên máy ảo Pixel_6 (`adb install -r`) | Thành công, không phải gỡ; giữ phiên đăng nhập |
| Tải đơn qua `http://10.0.2.2:3000` | Màn Giao Hàng có đủ 5 đơn hôm nay, không có dòng "Đang xem dữ liệu lúc …" (dữ liệu tải mới) |
| Ghi nợ chặn `http` trước phát hành | `docs/master-plan.md` mục 7 Rủi ro |

## US1 - Đăng nhập liền mạch (2026-11-11, máy ảo Pixel_6, bản thật, tài khoản thử giả 0900000020 có 20 đơn hôm nay + 20 đơn ngày mai)

| Kiểm tra | Kết quả | Ảnh |
|---|---|---|
| Bấm Đăng nhập | Khung nhập đóng ngay, chỗ nút Đăng nhập thành vòng tải "Đang vào…" | `screens/login-loading.png` |
| Tải xong | Xe chạy đi, giấy xé lộ màn chính đã có đủ 20 thẻ, số trên đầu 20 · 0 · 2; không thấy màn trống | `screens/login-tear-with-orders.png`, `screens/login-home-ready.png` |
| Sai mật khẩu | Khung trượt lên lại, giữ số điện thoại, ô mật khẩu trống, báo "Số điện thoại hoặc mật khẩu không đúng" | `screens/login-wrong-password.png` |
| Trang quản lý | Dùng trang đăng nhập riêng, không truyền `prepare`/`onBusyChanged`; `flutter analyze` sạch, test core giữ nguyên hành vi cũ | — |
| Mất mạng quá 8 giây, giảm chuyển động | Kiểm bằng test widget (`session_gate_test`, `intro_overlay_test`); thử tay ở bước kiểm chứng cuối (T044) | — |

Test: core 128 → thêm 12 (đạt hết), app thêm 4 (đạt hết); test cũ "mất mạng có thời điểm bản sao" sửa cách dựng (mở lại app bằng controller mới) vì màn không còn tải lại ngay sau khi vừa tải.
