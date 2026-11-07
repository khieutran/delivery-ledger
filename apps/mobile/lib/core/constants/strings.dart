class AppStrings {
  AppStrings._();
  // APP INFO
  static const String appName = 'SỔ GIAO HÀNG';
  static const String appTitle = 'SỔ GIAO HÀNG';
  static const String copyright = '© 2026 tvkhieu98';
  static const String staffName = 'NHÂN VIÊN GIAO HÀNG'; // Can be changed per user

  // NAVIGATION
  static const String delivery = 'Giao hàng';
  static const String income = 'Thu nhập';
  static const String add = 'Thêm';

  // DELIVERY SCREEN
  static const String todayOrders = 'Đơn hàng hôm nay';
  static const String addOrder = 'Thêm đơn';
  static const String pasteRawText = 'Dán văn bản';
  static const String choosePackage = 'Chọn gói';
  static const String orderNumber = 'Đơn #';
  static const String noOrders = 'Chưa có đơn hàng nào';
  static const String selectDate = 'Chọn ngày';

  // ORDER FIELDS
  static const String customerName = 'Tên khách hàng';
  static const String phoneNumber = 'Số điện thoại';
  static const String ceremonyDate = 'Ngày cúng';
  static const String ceremonyTime = 'Giờ cúng';
  static const String address = 'Địa chỉ';
  static const String packageName = 'Tên gói';
  static const String notes = 'Ghi chú';
  static const String gifts = 'Quà tặng';
  static const String deposit = 'Tiền cọc';
  static const String totalPrice = 'Tổng tiền';
  static const String remaining = 'Còn lại';
  static const String distance = 'Khoảng cách';

  // INCOME SCREEN
  static const String selectYear = 'Chọn năm';
  static const String monthlyIncome = 'Thu nhập tháng';
  static const String dailyIncome = 'Thu nhập ngày';
  static const String totalIncome = 'Tổng thu nhập';
  static const String orderFee = 'Phí đơn hàng';
  static const String distanceFee = 'Phí khoảng cách';
  static const String tip = 'Tiền tip';
  static const String workingDays = 'Ngày làm việc';

  // MONTHS (Vietnamese)
  static const List<String> months = [
    'Tháng 1',
    'Tháng 2',
    'Tháng 3',
    'Tháng 4',
    'Tháng 5',
    'Tháng 6',
    'Tháng 7',
    'Tháng 8',
    'Tháng 9',
    'Tháng 10',
    'Tháng 11',
    'Tháng 12',
  ];

  // BUTTONS
  static const String save = 'Lưu';
  static const String cancel = 'Hủy';
  static const String confirm = 'Xác nhận';
  static const String delete = 'Xóa';
  static const String edit = 'Sửa';
  static const String close = 'Đóng';
  static const String parse = 'Phân tích';

  // MESSAGES
  static const String orderSaved = 'Đơn hàng đã được lưu!';
  static const String orderDeleted = 'Đơn hàng đã xóa!';
  static const String parseSuccess = 'Phân tích thành công!';
  static const String parseError = 'Không thể phân tích văn bản. Vui lòng kiểm tra lại.';
  static const String emptyField = 'Vui lòng điền đầy đủ thông tin';

  // CURRENCY
  static const String currency = 'VND';
  static const String currencySymbol = '₫';
}
