/// Parsed order data - DTO for parsed text
/// Use this with OrderRepository.createOrderFromText()
class ParsedOrderData {
  final String customerName; // Khách hàng: chị An, a Nam
  final String phoneNumber; // Liên hệ: 0900000001 - 0900000002
  final String ceremonyType; // Mẫu cúng: THÔI NÔI BÉ TRAI, NHÀ MỚI
  final String? packageName; // Gói cúng: Gói 1, Gói 2, Gói 3
  final DateTime ceremonyDate; // Ngày cúng: 8/2/2026
  final String? ceremonyTime; // Giờ cúng: 9:00 A.M
  final String ceremonyAddress; // Địa chỉ
  final String? notes; // Note: full text
  final String? gifts; // Quà tặng extracted
  final int deposit; // Tiền cọc: 500000
  final int totalPrice; // Giá: 2670000
  final String rawText; // Original text

  ParsedOrderData({
    required this.customerName,
    required this.phoneNumber,
    required this.ceremonyType,
    this.packageName,
    required this.ceremonyDate,
    this.ceremonyTime,
    required this.ceremonyAddress,
    this.notes,
    this.gifts,
    this.deposit = 0,
    required this.totalPrice,
    required this.rawText,
  });

  /// Convert to items list for OrderRepository.createOrderFromText()
  List<Map<String, dynamic>> toItemsList() {
    if (packageName == null || packageName!.isEmpty) {
      return [];
    }

    return [
      {'name': packageName!, 'unit': 'bộ', 'quantity': 1},
    ];
  }

  /// Format for display
  String toDisplayString() {
    final buffer = StringBuffer();
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('📋 THÔNG TIN ĐƠN HÀNG');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    buffer.writeln('👤 Khách hàng: $customerName');
    buffer.writeln('📞 Liên hệ: $phoneNumber');
    buffer.writeln('🎎 Mẫu cúng: $ceremonyType');
    if (packageName != null) {
      buffer.writeln('📦 Gói cúng: $packageName');
    }
    buffer.writeln('📅 Ngày cúng: ${ceremonyDate.day}/${ceremonyDate.month}/${ceremonyDate.year}');
    if (ceremonyTime != null) {
      buffer.writeln('🕐 Giờ cúng: $ceremonyTime');
    }
    buffer.writeln('📍 Địa chỉ: $ceremonyAddress');
    if (notes != null && notes!.isNotEmpty) {
      buffer.writeln('📝 Note: $notes');
    }
    buffer.writeln('💰 Giá: ${_formatPrice(totalPrice)}');
    buffer.writeln('💳 Tiền cọc: ${deposit > 0 ? _formatPrice(deposit) : "Không có"}');
    buffer.writeln('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    return buffer.toString();
  }

  static String _formatPrice(int price) {
    final str = price.toString();
    final buffer = StringBuffer();
    int count = 0;
    for (int i = str.length - 1; i >= 0; i--) {
      buffer.write(str[i]);
      count++;
      if (count == 3 && i > 0) {
        buffer.write(',');
        count = 0;
      }
    }
    return buffer.toString().split('').reversed.join();
  }

  @override
  String toString() {
    return 'ParsedOrderData(customer: $customerName, phone: $phoneNumber, '
        'type: $ceremonyType, package: $packageName, date: $ceremonyDate, '
        'time: $ceremonyTime, price: $totalPrice, deposit: $deposit)';
  }
}

/// Dữ liệu đơn có thể sửa trước khi lưu; trường không đọc được để rỗng.
class OrderDraft {
  const OrderDraft({
    required this.customerName,
    required this.phones,
    required this.district,
    required this.address,
    required this.templateName,
    required this.orderDate,
    required this.ceremonyDate,
    required this.ceremonyTime,
    required this.packageName,
    required this.priceVnd,
    required this.depositVnd,
    required this.note,
    required this.staffLabel,
  });

  final String customerName;
  final List<String> phones;
  String get primaryPhone => phones.isEmpty ? '' : phones.first;
  final String district;
  final String address;
  final String templateName;
  final DateTime? orderDate;
  final DateTime? ceremonyDate;
  final String? ceremonyTime;
  final String? packageName;
  final int? priceVnd;
  final int depositVnd;
  final String note;
  final String staffLabel;

  OrderDraft copyWith({
    String? customerName,
    List<String>? phones,
    String? district,
    String? address,
    String? templateName,
    DateTime? ceremonyDate,
    String? ceremonyTime,
    bool clearTime = false,
    String? packageName,
    int? priceVnd,
    int? depositVnd,
    String? note,
  }) {
    return OrderDraft(
      customerName: customerName ?? this.customerName,
      phones: phones ?? this.phones,
      district: district ?? this.district,
      address: address ?? this.address,
      templateName: templateName ?? this.templateName,
      orderDate: orderDate,
      ceremonyDate: ceremonyDate ?? this.ceremonyDate,
      ceremonyTime: clearTime ? null : ceremonyTime ?? this.ceremonyTime,
      packageName: packageName ?? this.packageName,
      priceVnd: priceVnd ?? this.priceVnd,
      depositVnd: depositVnd ?? this.depositVnd,
      note: note ?? this.note,
      staffLabel: staffLabel,
    );
  }
}
