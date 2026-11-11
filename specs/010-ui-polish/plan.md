# Implementation Plan: Tối ưu cảm giác dùng app nhân viên

**Branch**: `010-ui-polish` | **Date**: 2026-11-11 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/010-ui-polish/spec.md`

## Summary

Làm cho app nhân viên chạy liền mạch và mượt mà không đổi chức năng: (1) đăng nhập xong thì tải sẵn đơn hôm nay dưới vòng tải rồi mới dựng màn chính và chạy hoạt ảnh mở màn hiện có (R1, R2); (2) thẻ chớp chỉ vẽ lại nền, mỗi thẻ một lớp vẽ, tab Chờ liên hệ dựng dần, hoãn tự tải khi đang vuốt, thẻ mới có hiệu ứng (R3, R4); (3) kéo thẻ nổi lên có bóng và rung (R5); (4) xin tần số màn hình cao nhất (R6); (5) bản cài thật kết nối được đúng máy chủ trong mạng nhà, có lệnh `make apk` (R7). Đo trên máy thật bằng bản profile trước và sau khi sửa (R8). Không đổi backend.

## Technical Context

**Language/Version**: Dart 3.10, Flutter 3.38.10; Kotlin (MainActivity), Gradle Kotlin DSL (Android).

**Primary Dependencies**: Có sẵn: Hive, `so_giao_hang_core`. Thêm `integration_test` (đi kèm Flutter SDK) vào `dev_dependencies` cho test đo (R8). Không thêm thư viện chạy trong app.

**Storage**: Không đổi.

**Testing**: `flutter_test` (unit, widget) trong `make check`; `integration_test` + `flutter drive --profile` trên máy thật cho đo hiệu năng (ngoài `make check`).

**Target Platform**: Android (máy thật của chủ dự án để đo; máy ảo API 36 cho chạy thử chức năng).

**Project Type**: Mobile app và package dùng chung trong monorepo.

**Performance Goals**: 0 khung hình trễ khi vuốt 10 giây mỗi tab với 20 đơn, 5 thẻ chớp, ở 60 Hz (SC-002); vòng tải sau đăng nhập dưới 2 giây với 20 đơn trên mạng nhà (SC-001).

**Constraints**: Giữ nguyên giao diện đã duyệt (Phase 3 mở đầu, feature 009 thẻ và màu); giảm chuyển động thì bỏ hiệu ứng; không cho `http` ra ngoài mạng nội bộ ở bản thật (R7); trang quản lý không đổi hành vi.

**Scale/Scope**: Một màn đăng nhập (overlay), hai tab, màn Xem tuyến; khoảng 20 đơn mỗi tab.

## Constitution Check

| Nguyên tắc | Kết quả |
|---|---|
| I. Đặc tả trước | Đạt. Spec chờ chủ dự án duyệt; spec đã chỉnh FR-003, FR-005, FR-009, FR-012 theo research |
| II. Test trước | Đạt, mỗi task code có task test đứng trước; phần Android (Kotlin, Gradle) kiểm bằng build và chạy thật trong quickstart vì không có khung test |
| III. Tiền do server tính | Không liên quan |
| IV. Phân quyền ở backend | Không đổi backend |
| V. Chịu được mất mạng | Đạt. Tải sẵn lỗi hoặc quá 8 giây vẫn vào màn chính với bản lưu (R1) |
| VI. Trung tính, không lộ bí mật | Đạt. Mật khẩu tài khoản thử truyền qua `--dart-define` lúc chạy đo, không ghi vào repo; IP nhà không ghi vào repo (R7, R8) |
| VII. Riêng tư vị trí | Không đổi |
| VIII. Đơn giản | Đạt. Không thêm thư viện chạy trong app; `integration_test` là gói SDK chỉ dùng để đo (lý do: FR-014 cần số liệu lặp lại được); tần số cao tự viết 15 dòng thay vì plugin (R6) |
| IX. Cấu trúc | Đạt, theo bảng dưới; `AppearOnce` dùng ở hai màn của cùng tính năng nên nằm trong `assigned_orders/presentation/widgets` |

## Project Structure

### Documentation (this feature)

```text
specs/010-ui-polish/
├── spec.md
├── plan.md
├── research.md
├── data-model.md          # không có dữ liệu mới; ghi trạng thái màn chờ
├── quickstart.md
├── contracts/ui.md        # hành vi màn chờ, thẻ, kéo, lệnh build
├── checklists/requirements.md
└── tasks.md               # do /speckit-tasks tạo
```

### Source Code (repository root)

```text
packages/core/lib/src/
├── auth/
│   ├── session_gate.dart            # SỬA: tham số prepare, chỉ dựng signedIn khi ready (R1)
│   └── login_form.dart              # SỬA: callback onBusyChanged, xóa mật khẩu khi lỗi (R2)
└── intro/
    └── intro_overlay.dart           # SỬA: ẩn form khi bận, vòng tải "Đang vào…", chờ ready mới chạy hoạt ảnh ra (R1, R2)
packages/core/test/
├── auth/session_gate_test.dart      # SỬA/THÊM test prepare, timeout, không truyền prepare
├── auth/login_form_test.dart        # SỬA/THÊM test onBusyChanged, xóa mật khẩu khi lỗi
└── intro/intro_overlay_test.dart    # SỬA/THÊM test đóng form, vòng tải, lỗi mở lại

apps/mobile/
├── lib/
│   ├── main.dart                    # SỬA: truyền orders.refresh cho AuthGate
│   ├── features/auth/presentation/widgets/auth_gate.dart   # SỬA: truyền prepare = orders.refresh
│   └── features/assigned_orders/presentation/
│       ├── controllers/assigned_orders_controller.dart     # SỬA: isFresh(within) để màn không tải hai lần (R1)
│       ├── screens/
│       │   ├── assigned_orders_screen.dart  # SỬA: bỏ tải lặp khi vừa tải; cờ đang vuốt; Chờ liên hệ dùng builder + key (R4)
│       │   ├── today_view.dart              # SỬA: RepaintBoundary, AppearOnce, proxyDecorator, rung (R3–R5)
│       │   └── route_view.dart              # SỬA: proxyDecorator, rung (R5)
│       └── widgets/
│           ├── flashing_card.dart           # SỬA: nhận child dựng sẵn, chỉ vẽ lại nền (R3)
│           ├── delivery_card.dart           # SỬA: tách nền khỏi nội dung (R3)
│           ├── appear_once.dart             # MỚI: hiệu ứng thẻ mới 200 ms (R4)
│           └── lifted_card.dart             # MỚI: liftedCardDecorator cho kéo thẻ (R5)
├── test/features/… (test tương ứng, xem tasks)
├── integration_test/scroll_perf_test.dart  # MỚI: đo vuốt (R8)
├── android/app/build.gradle.kts             # SỬA: sinh network_security_config theo API_BASE_URL (R7)
├── android/app/src/main/AndroidManifest.xml # SỬA: networkSecurityConfig
├── android/app/src/main/kotlin/…/MainActivity.kt # SỬA: tần số cao nhất (R6)
└── pubspec.yaml                             # SỬA: dev_dependencies integration_test
Makefile                                     # SỬA: apk, apk-profile, perf (R7, R8)
scripts/seed-perf-orders.sh                  # MỚI: 20 đơn hôm nay + 20 đơn chờ cho tài khoản thử (R8)
README.md                                    # SỬA: cách build bản thật, đo hiệu năng
```

**Structure Decision**: Theo `docs/structure-standard.md` mục 4 (chia theo tính năng) và mục 2 (`scripts/` cho script vận hành). `integration_test/` là thư mục chuẩn của Flutter ở gốc app; cần thêm vào chuẩn cấu trúc (task cập nhật `docs/structure-standard.md` lên 1.8).

## Complexity Tracking

| Điểm khác thường | Vì sao cần | Cách đơn giản hơn bị loại vì |
|---|---|---|
| Sinh `network_security_config.xml` lúc build bằng Gradle | Android chỉ nhận IP cụ thể, không nhận dải; IP nhà không được vào repo | Bật `usesCleartextTraffic` cho bản thật mở `http` cho mọi địa chỉ |
| Thư mục mới `apps/mobile/integration_test/` | Đo hiệu năng lặp lại được trên máy thật (FR-014) | Đo bằng mắt không ra số |
