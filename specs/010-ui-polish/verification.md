# Verification: Tối ưu cảm giác dùng app nhân viên

## US5 - Bản cài thật (2026-11-11)

| Kiểm tra | Kết quả |
|---|---|
| `make apk HOST=10.0.2.2` | Build được, `~/Downloads/so-giao-hang.apk` 52 MB (bản gỡ lỗi 148 MB), dưới 74 MB (SC-004) |
| Cài đè lên bản gỡ lỗi trên máy ảo Pixel_6 (`adb install -r`) | Thành công, không phải gỡ; giữ phiên đăng nhập |
| Tải đơn qua `http://10.0.2.2:3000` | Màn Giao Hàng có đủ 5 đơn hôm nay, không có dòng "Đang xem dữ liệu lúc …" (dữ liệu tải mới) |
| Ghi nợ chặn `http` trước phát hành | `docs/master-plan.md` mục 7 Rủi ro |
