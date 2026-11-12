# Contract: màn Giao Hàng và API dùng lại

## API (không đổi máy chủ)

| Việc | Gọi | Ghi chú |
|---|---|---|
| Tải đơn đang giữ | `GET /me/orders` | như Phase 3; dùng để tính ngày tới (R7) và đơn quá hạn đang chạy (R8) |
| Tải tuyến một ngày | `GET /me/route?day=yyyy-MM-dd` | hôm nay và từng ngày tới có đơn Đã liên hệ; có `lateMinutes`, `status`, `reasons`, `stops[]` kèm `run` |
| Chốt tuyến hoặc lưu thứ tự trong ngày | `POST /me/route/confirm` `{day, orderIds}` | `orderIds` đủ mọi đơn của tuyến ngày đó; `409 ROUTE_STALE` khi danh sách lệch (R6) |
| Xuất phát, điểm, Tới nơi, Hủy, Sửa km | `/me/runs*` | như Phase 5, qua `RunQueue` |

## Màn Giao Hàng

| Phần | Hành vi |
|---|---|
| Tab | `Đang giao (N)` trái, `Chờ liên hệ (N)` phải; mở app hoặc quay lại màn → Đang giao |
| Số trên đầu | theo `HeaderCounts`; ô Trễ nền trắng chữ đỏ khi > 0 |
| Danh sách | `RefreshIndicator` cả hai tab, kéo được cả khi trống; không có nút làm mới; không có thanh đáy |
| Dòng báo | "Đang xem dữ liệu lúc HH:mm dd/MM" khi dùng bản lưu; dòng báo đơn bị lấy lại của Phase 5 |
| Tự tải lại | 2 phút khi có mạng; 10 giây khi lần trước lỗi mạng; dừng khi app ở nền; tải ngay khi trở lại |

## Tab Đang giao

- Dòng đầu: ngày dương và âm lịch hôm nay, nút `Cả tuyến` (bản đồ các đơn chưa tới theo thứ tự hiện tại, FR-005 Phase 4).
- Đơn đang chạy quá hạn từ hôm trước nằm trên cùng, không số, ghi ngày hẹn.
- Thẻ `DeliveryCard` (khóa `delivery-card-<id>`):
  - Tầng 1: số thứ tự, tên, `mã · gói`, địa chỉ; góc phải giờ có mặt chữ lớn và "giờ có mặt" (không giờ: "Chưa hẹn giờ").
  - Tầng 2: dòng trạng thái "Chờ giao" | "Đang giao · xuất phát HH:mm" | nhãn "✓ Đã giao HH:mm · N km"; "Chưa đồng bộ" khi còn thao tác chờ.
  - Tầng 3 (không có khi đã giao): `run-call-<id>` Gọi, `run-maps-<id>` Chỉ đường, `run-start-<id>` Xuất phát hoặc `run-arrive-<id>` Tới nơi.
  - Cảnh báo: dải `late-banner-<id>` "Gần trễ" ··· "Còn N phút" hoặc "Trễ giờ" ··· "Trễ N phút"; nền chớp 600 ms; giảm chuyển động thì đứng yên.
  - Chạm thẻ → chi tiết; giữ ~0,5 giây trên thẻ chưa tới → kéo; ngữ nghĩa có thao tác "Đưa lên trước", "Đưa xuống sau".
- Trống: "Hôm nay chưa có đơn giao" và nút sang tab Chờ liên hệ.

## Tab Chờ liên hệ

- Ô `upcoming-tomorrow` khi ngày mai có đơn Đã liên hệ: "Tuyến ngày mai dd/MM", "N đơn đã liên hệ · Chưa chốt | ✓ Đã chốt HH:mm | Cần chốt lại: lý do"; nút `route-confirm` khi chưa chốt hoặc cần chốt lại (cần mạng), nút `route-open-<day>` Xem tuyến. Không có thì dòng `upcoming-tomorrow-empty`: "Ngày mai dd/MM chưa có đơn" hoặc "Ngày mai dd/MM còn N đơn chờ liên hệ, gọi xong mới chốt được tuyến".
- Ô ngày trên đầu: tab Đang giao ghi hôm nay, tab Chờ liên hệ ghi ngày mai; Đã liên hệ chỉ đếm đơn từ ngày mai.
- Dòng `upcoming-<day>` cho mỗi ngày sau ngày mai: ngày, số đơn, trạng thái; bấm mở Xem tuyến.
- Thẻ chờ giữ như Phase 4 (Gọi, Chỉ đường, Từ chối, Đã liên hệ).

## Màn Xem tuyến (một ngày tới)

- Tiêu đề ngày; khung trạng thái chốt như Phase 4; thẻ `DeliveryCard` không có nút chính; dòng chặng giữa hai thẻ chỉ hiện khi có cảnh báo Sát giờ hoặc Sai thứ tự giờ, kèm nút từ chối gợi ý lý do (FR-009, FR-010 Phase 4); giữ lâu kéo để sắp xếp; nút `route-confirm` ở cuối.

## Chi tiết đơn

- Thông tin đầy đủ như hiện có; thêm theo trạng thái: Hủy xuất phát (đang chạy), Xem ảnh và Sửa km (đã tới), `move-up` Đưa lên trước và `move-down` Đưa xuống sau (đơn chưa tới của hôm nay hoặc ngày đang xem tuyến).
