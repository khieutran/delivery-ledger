# PROJECT MEMORY - SỔ GIAO HÀNG MOBILE APP

## OVERVIEW
- **Tên ứng dụng**: Sổ Giao Hàng (package `so_giao_hang`, định danh `com.tvkhieu98.sogiaohang`)
- **Lưu ý thương hiệu**: tên trung tính, không đưa tên, logo, dữ liệu của khách hàng vào code
- **Nền tảng**: Flutter (iOS, Android)
- **Ngôn ngữ**: Dart (SDK >=3.5.0), Flutter 3.24.5 tại `~/flutter`
- **Version**: 1.0.0+1
- **Mục đích**: Ứng dụng quản lý đơn hàng giao đồ cúng cho nhân viên giao hàng
- **Tác giả**: © 2026 tvkhieu98

---

## ARCHITECTURE PATTERN
**MVVM (Model-View-ViewModel)** với cấu trúc 3 lớp:

```
lib/
├── core/              # Shared utilities, constants, theme
├── data/              # Models, repositories, local database
├── presentation/      # Screens, viewmodels, widgets
└── main.dart          # Entry point
```

---

## STATE MANAGEMENT
- **Provider** (ChangeNotifierProvider)
- **BaseViewModel**: Abstract class cung cấp state management cơ bản (idle, loading, success, error)
- 2 ViewModels chính:
  - `DeliveryViewModel`: Quản lý đơn hàng
  - `IncomeViewModel`: Quản lý thu nhập

---

## DATABASE
- **Hive** (NoSQL local database)
- **10 boxes** (tables):
  1. `orders` - Đơn hàng
  2. `deliveries` - Bản ghi giao hàng
  3. `roles` - Vai trò (Staff, Manager)
  4. `users` - Người dùng
  5. `customers` - Khách hàng
  6. `ceremony_items` - Vật phẩm cúng
  7. `ceremony_templates` - Mẫu cúng
  8. `ceremony_template_items` - Vật phẩm trong mẫu
  9. `order_items` - Vật phẩm trong đơn
  10. `settings` - Cài đặt

- **Singleton pattern**: `DatabaseService.instance`
- **Type IDs**: 0-8 cho các models

---

## MODELS (9 models với Hive adapters)

### Core Models:
1. **OrderModel** (typeId: 0)
   - FK: customerId, ceremonyTemplateId
   - Fields: ceremonyDate, ceremonyTime, ceremonyAddress, totalPrice, discount, deposit, remaining, status
   - Snapshot pattern: snapshotCustomerName, snapshotPhoneNumber, snapshotTemplateName
   - Status: pending, confirmed, delivered, cancelled

2. **DeliveryModel** (typeId: 1)
   - Bản ghi giao hàng để tính thu nhập

3. **CustomerModel** (typeId: 4)
   - Thông tin khách hàng

4. **UserModel** (typeId: 3)
   - Nhân viên/người dùng

5. **RoleModel** (typeId: 2)
   - Vai trò: Staff, Manager

### Ceremony Models:
6. **CeremonyItemModel** (typeId: 5)
7. **CeremonyTemplateModel** (typeId: 6)
8. **CeremonyTemplateItemModel** (typeId: 7)

### Junction Model:
9. **OrderItemModel** (typeId: 8)

---

## REPOSITORIES (8 repositories)
- `OrderRepository` - CRUD orders, createOrderFromText()
- `DeliveryRepository` - Deliveries, income calculations
- `CustomerRepository` - Customer management
- `UserRepository` - User management
- `RoleRepository` - Role management
- `CeremonyItemRepository` - Ceremony items
- `CeremonyTemplateRepository` - Ceremony templates
- `OrderItemRepository` - Order items

---

## SCREENS (4 màn hình chính)

### 1. HomeScreen
- Bottom navigation với 3 tabs
- Dùng IndexedStack để giữ state các screens

### 2. DeliveryScreen (V2)
- Hiển thị đơn hàng theo ngày
- Calendar picker để chọn ngày
- Parse text order từ Zalo/Excel
- CRUD orders
- Mark as delivered

### 3. IncomeScreen
- Xem thu nhập theo tháng/ngày
- Calendar hiển thị ngày làm việc
- Income breakdown: order fee, distance fee, tip
- Year/month selector

### 4. AddScreen
- Thêm đơn hàng mới
- Parse raw text input

---

## TEXT PARSER (OrderTextParser)
**Tính năng đặc biệt**: Parse đơn hàng từ tin nhắn Zalo hoặc Excel

### 3 formats hỗ trợ:
1. **Format 1 - Zalo-style**: Có labels (Name:, MC:, Date:, Time:, Add:, SĐT:, Note:, Giá:)
2. **Format 2 - Excel với STT**: Tab-separated, bắt đầu bằng số thứ tự
3. **Format 3 - Excel không STT**: Tab-separated, bắt đầu bằng mã nhân viên

### Parse được:
- Customer name (clean suffixes: mctg, nĐT, etc.)
- Phone numbers (format: "0900000001 - 0900000002")
- Ceremony date (dd/mm/yyyy)
- Ceremony time (format: "9:00 A.M")
- Address
- Package name (Gói 1, Gói 2, etc.)
- Total price (parse từ "3.965.000" → 3965000)
- Deposit (parse từ "đã cọc 500k" → 500000)
- Gifts (extract từ "tặng 2 tháp sen vàng")
- Notes

---

## THEME & STYLING
- **Material 3** design
- **Primary color**: Dark Blue (AppColors.darkBlue)
- **Background**: Light Blue
- **Theme files**:
  - `app_theme.dart` - ThemeData configuration
  - `design_tokens.dart` - Design system tokens
  - `colors.dart` - Color constants
  - `dimensions.dart` - Spacing, sizing, font sizes

---

## WIDGETS (Reusable components)
- `AppFooter` - Bottom navigation bar
- `AppHeader` - Custom app header
- `OrderCardV2` - Card hiển thị đơn hàng
- `SectionCard` - Card section wrapper
- `StatusBadge` - Badge hiển thị trạng thái

---

## KEY DEPENDENCIES
```yaml
dependencies:
  hive: ^2.2.3                    # Local database
  hive_flutter: ^1.1.0            # Hive Flutter integration
  provider: ^6.1.5+1              # State management
  intl: ^0.19.0                   # Internationalization
  url_launcher: ^6.2.4            # Open URLs
  path_provider: ^2.1.5           # File paths
  table_calendar: ^3.2.0          # Calendar widget

dev_dependencies:
  hive_generator: ^2.0.1          # Generate Hive adapters
  build_runner: ^2.4.13           # Code generation
```

---

## NAVIGATION FLOW
```
main.dart
  └─ SoGiaoHangApp (MultiProvider)
      └─ HomeScreen (Bottom Navigation)
          ├─ Tab 0: DeliveryScreenV2
          ├─ Tab 1: IncomeScreen
          └─ Tab 2: AddScreen
```

---

## IMPORTANT CONVENTIONS

### Code Style:
- Comments chi tiết bằng tiếng Việt và English
- File headers với purpose description
- ViewModel setters: setLoading(), setSuccess(), setError()
- ID generation: timestamp-based với optional prefix

### Data Flow:
```
Screen → ViewModel → Repository → DatabaseService → Hive Box
```

### Vietnamese Context:
- Currency: VND (₫)
- Date format: dd/mm/yyyy
- Time format: 12-hour với A.M/P.M
- Language: Vietnamese UI strings

---

## KEY FEATURES

### 1. Order Management
- Tạo đơn từ text paste (Zalo/Excel)
- Xem đơn theo ngày
- Mark delivered
- Edit/Delete orders (long-press → Chỉnh sửa)
- START/END delivery session buttons

### 2. Income Tracking
- Tính thu nhập theo tháng
- Daily breakdown
- Calendar view với working dates
- Multiple fee types (order, distance, tips)

### 3. Offline-First
- Toàn bộ data lưu local qua Hive
- Không cần internet
- Fast performance

### 4. Delivery Workflow
- **START**: `DeliveryViewModel.startDeliveries()` tạo bản ghi giao hàng cho đơn chờ, chuyển đơn sang confirmed
- **HOÀN THÀNH ĐƠN**: bắt buộc nhập km, gọi `DeliveryViewModel.completeDelivery()`, ghi thu nhập và chuyển đơn sang delivered
- **END**: không tự hoàn thành đơn, chỉ báo còn bao nhiêu đơn cần nhập km và tip
- Ảnh trước/giữa/sau vẫn là giả lập, chưa lưu ảnh thật

---

## FEE CALCULATION (CENTRALIZED)

### FeeCalculator (`lib/core/utils/fee_calculator.dart`)
**SINGLE SOURCE OF TRUTH** - All fee calculations use this class.

#### Business Rules:
- **First order of day**: 120,000 VND
- **Subsequent orders**: 100,000 VND
- **Free distance**: 15 km
- **Distance fee**: 5,000 VND/km (after free distance)

#### Usage:
```dart
FeeCalculator.calculateOrderFee(orderSequence);
FeeCalculator.calculateDistanceFee(distanceKm);
FeeCalculator.calculateTotalIncome(orderSequence: 1, distanceKm: 20, tip: 50000);
FeeCalculator.formatCurrency(120000); // "120.000đ"
```

#### Files Updated to Use FeeCalculator:
- `delivery_repository.dart` - Delegates to FeeCalculator
- `delivery_model.dart` - Constructor uses FeeCalculator
- `detail_delivery_screen.dart` - Uses FeeCalculator for all pricing
- `IncomeCalculator` - Now delegates to FeeCalculator (backward compat)

---

## DELIVERY WORKFLOW DETAILS

- Tiền đơn tính lúc hoàn thành theo `getNextOrderSequence()`: số đơn đã hoàn thành trong ngày + 1, nên đơn hủy không chiếm mức 120k của đơn đầu.
- Hoàn thành lại một đơn đã xong thì giữ nguyên bản ghi cũ, không tính tiền hai lần.
- App chỉ có một người dùng: `DatabaseService.defaultUserId`.
- Tab Thu nhập tải lại mỗi lần mở (`IncomeViewModel.refresh()`).

---

## EDIT ORDER FEATURE

### Edit Order Dialog (`lib/presentation/screens/delivery/widgets/edit_order_dialog.dart`)
- Pre-fills all order fields
- Edit: customer name, phone, date, time, address, package, notes, deposit, total
- Mở bằng nhấn giữ thẻ đơn
- Status selector chips: Pending/Confirmed/Cancelled. "Đã giao" chỉ đạt được qua HOÀN THÀNH ĐƠN; đơn đã giao ẩn phần chọn trạng thái
- Saves via `DeliveryViewModel.updateOrder()`

---

## GENERATED FILES
- `*.g.dart` files - Generated by hive_generator
- Run code generation: `flutter pub run build_runner build`

---

## ASSETS
- Hiện không có asset. Icon app vẫn là icon Flutter mặc định.

---

## PLATFORM SUPPORT
- iOS (ios/)
- Android (android/)
- Portrait orientation only

---

## LAST UPDATED
- Date: November 6, 2026
- Version: 1.0.0+1
- Changes:
  - Đổi tên app, gỡ logo và dữ liệu mẫu của khách
  - Nối luồng START, HOÀN THÀNH ĐƠN, END vào bảng deliveries
  - Sửa sắp xếp giờ, thêm nút Lưu đơn ở tab Thêm, nối nút gọi khách và sửa đơn
  - Thêm test cho luồng giao hàng, FeeCalculator, PhoneLauncher
