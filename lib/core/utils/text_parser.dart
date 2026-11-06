// =============================================================================
// FILE: text_parser.dart
// PURPOSE: Parse raw order text into ParsedOrderData DTO
// =============================================================================
//
// UPDATED: Now returns ParsedOrderData instead of OrderModel
// Use OrderRepository.createOrderFromText() to create actual Order
//
// SUPPORTED FORMATS:
//
// FORMAT 1 (Zalo-style with labels):
// XÁC NHẬN ĐƠN HÀNG
// Name: Anh Nam - nĐT;
// MC: NHÀ MỚI;
// Date: 06/02/2026;
// Time: 11h cúng;
// Add: Tòa nhà mẫu...;
// SĐT: 0900000003 0900000004;
// Note: Gói 2 (tặng 2 tháp sen vàng, đã cọc 500k);
// Giá: 3.965.000;
//
// FORMAT 2 (Table/Excel-style with sequence number - starts with number):
// 53	P3 Minh	C Hoa	ChiNhanh	THÔI NÔI BÉ TRAI...
//
// FORMAT 3 (Table/Excel-style WITHOUT sequence number - starts with text):
// PT 2 Minh	chị An mctg	Mai	THÔI NÔI BÉ TRAI	06/02/2026	08/02/2026	9h cúng:00	Địa chỉ	SĐT	Notes	Giá
// =============================================================================

/// Parsed order data - DTO for parsed text
/// Use this with OrderRepository.createOrderFromText()
class ParsedOrderData {
  final String customerName;      // Khách hàng: chị An, a Nam
  final String phoneNumber;       // Liên hệ: 0900000001 - 0900000002
  final String ceremonyType;      // Mẫu cúng: THÔI NÔI BÉ TRAI, NHÀ MỚI
  final String? packageName;      // Gói cúng: Gói 1, Gói 2, Gói 3
  final DateTime ceremonyDate;    // Ngày cúng: 8/2/2026
  final String? ceremonyTime;     // Giờ cúng: 9:00 A.M
  final String ceremonyAddress;   // Địa chỉ
  final String? notes;            // Note: full text
  final String? gifts;            // Quà tặng extracted
  final int deposit;              // Tiền cọc: 500000
  final int totalPrice;           // Giá: 2670000
  final String rawText;           // Original text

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
      {
        'name': packageName!,
        'unit': 'bộ',
        'quantity': 1,
      },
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

/// OrderTextParser - Parses raw text into ParsedOrderData
/// 
/// Example usage:
/// ```dart
/// final rawText = "💮 XÁC NHẬN ĐƠN HÀNG 💮\nName: Chị A...";
/// final result = OrderTextParser.parse(rawText);
/// if (result.success) {
///   // Use data to create order via repository
///   final order = await orderRepo.createOrderFromText(
///     customerName: result.data!.customerName,
///     customerPhone: result.data!.phoneNumber,
///     ceremonyDate: result.data!.ceremonyDate,
///     // ...
///   );
/// }
/// ```
class OrderTextParser {
  OrderTextParser._();

  /// Parse raw text and return result
  static ParseResult parse(String rawText) {
    try {
      final text = rawText.trim();
      
      if (text.isEmpty) {
        return ParseResult.failure('Văn bản trống');
      }

      // Detect format and parse accordingly
      if (_isFormat1(text)) {
        return _parseFormat1(text);
      } else if (_isFormat2(text)) {
        return _parseFormat2(text);
      } else if (_isFormat3(text)) {
        return _parseFormat3(text);
      } else {
        // Try all formats
        final result1 = _parseFormat1(text);
        if (result1.success) return result1;
        
        final result2 = _parseFormat2(text);
        if (result2.success) return result2;
        
        final result3 = _parseFormat3(text);
        if (result3.success) return result3;
        
        return ParseResult.failure(
          'Không nhận dạng được định dạng văn bản. '
          'Vui lòng kiểm tra lại định dạng đơn hàng.'
        );
      }
    } catch (e) {
      return ParseResult.failure('Lỗi phân tích: ${e.toString()}');
    }
  }

  /// Check if text is Format 1 (Zalo-style with labels)
  static bool _isFormat1(String text) {
    final hasName = text.contains(RegExp(r'Name\s*:', caseSensitive: false));
    final hasDate = text.contains(RegExp(r'Date\s*:', caseSensitive: false));
    final hasPrice = text.contains(RegExp(r'Giá\s*:', caseSensitive: false));
    
    return hasName || (hasDate && hasPrice);
  }

  /// Check if text is Format 2 (Tab-separated table with sequence number)
  static bool _isFormat2(String text) {
    final hasTab = text.contains('\t');
    final startsWithNumber = RegExp(r'^\d+\s*\t').hasMatch(text);
    
    return hasTab && startsWithNumber;
  }

  /// Check if text is Format 3 (Tab-separated table WITHOUT sequence number)
  /// Starts with staff code like "PT 2 Minh", "P3 Minh", etc.
  static bool _isFormat3(String text) {
    final hasTab = text.contains('\t');
    // Starts with letters/codes, not pure numbers
    final startsWithCode = RegExp(r'^[A-Za-z]+\s*\d*\s+\w+\s*\t').hasMatch(text);
    // Or has at least 10 tab-separated fields
    final fields = text.split('\t');
    final hasEnoughFields = fields.length >= 10;
    
    return hasTab && (startsWithCode || hasEnoughFields) && !_isFormat2(text);
  }

  /// Parse Format 1: Zalo-style with labels
  /// Example:
  /// XÁC NHẬN ĐƠN HÀNG
  /// Name: Anh Nam - nĐT;
  /// MC: NHÀ MỚI;
  /// Date: 06/02/2026;
  /// Time: 11h cúng;
  /// Add: Tòa nhà mẫu...;
  /// SĐT: 0900000003 0900000004;
  /// Note: Gói 2 (tặng 2 tháp sen vàng, đã cọc 500k);
  /// Giá: 3.965.000;
  static ParseResult _parseFormat1(String text) {
    try {
      // Extract customer name and clean it
      final nameMatch = RegExp(
        r'Name\s*:\s*([^;]+)',
        caseSensitive: false,
      ).firstMatch(text);
      final rawName = _cleanField(nameMatch?.group(1) ?? '');
      final customerName = _cleanCustomerName(rawName);

      // Extract ceremony type (MC = Mâm Cúng)
      final mcMatch = RegExp(
        r'MC\s*:\s*([^;]+)',
        caseSensitive: false,
      ).firstMatch(text);
      final ceremonyType = _cleanField(mcMatch?.group(1) ?? '');

      // Extract date
      final dateMatch = RegExp(
        r'Date\s*:\s*(\d{1,2}[/\-\.]\d{1,2}[/\-\.]\d{2,4})',
        caseSensitive: false,
      ).firstMatch(text);
      final dateStr = dateMatch?.group(1) ?? '';
      final ceremonyDate = _parseDate(dateStr);

      // Extract time and format it
      final timeMatch = RegExp(
        r'Time\s*:\s*([^;]+)',
        caseSensitive: false,
      ).firstMatch(text);
      final rawTime = _cleanField(timeMatch?.group(1) ?? '');
      final ceremonyTime = _formatTime(rawTime);

      // Extract address
      final addMatch = RegExp(
        r'Add\s*:\s*([^;]+)',
        caseSensitive: false,
      ).firstMatch(text);
      final address = _cleanField(addMatch?.group(1) ?? '');

      // Extract phone numbers and format
      final phoneMatch = RegExp(
        r'SĐT\s*:\s*([^;]+)',
        caseSensitive: false,
      ).firstMatch(text);
      final rawPhone = _cleanField(phoneMatch?.group(1) ?? '');
      final phoneNumber = _formatPhoneNumbers(rawPhone);

      // Extract notes
      final noteMatch = RegExp(
        r'Note\s*:\s*([^;]+)',
        caseSensitive: false,
      ).firstMatch(text);
      final rawNotes = _cleanField(noteMatch?.group(1) ?? '');
      
      // Extract package name from notes (Gói 1, Gói 2, etc.)
      final packageName = _extractPackageName(rawNotes);
      
      // Clean notes (remove deposit info for display)
      final notes = _cleanNotes(rawNotes);

      // Extract price
      final priceMatch = RegExp(
        r'Giá\s*:\s*([\d\.,]+)',
        caseSensitive: false,
      ).firstMatch(text);
      final priceStr = priceMatch?.group(1) ?? '';
      final totalPrice = _parsePrice(priceStr);

      // Extract deposit from notes (đã cọc 500k, cọc 200K, etc.)
      final deposit = _extractDeposit(rawNotes);

      // Extract gifts from notes
      final gifts = _extractGifts(rawNotes);

      // Validate required fields
      if (customerName.isEmpty) {
        return ParseResult.failure('Không tìm thấy tên khách hàng');
      }
      if (ceremonyDate == null) {
        return ParseResult.failure('Không tìm thấy ngày cúng hợp lệ');
      }
      if (totalPrice == 0) {
        return ParseResult.failure('Không tìm thấy giá tiền');
      }

      // Create ParsedOrderData
      final data = ParsedOrderData(
        customerName: customerName,
        phoneNumber: phoneNumber,
        ceremonyType: ceremonyType,
        packageName: packageName,
        ceremonyDate: ceremonyDate,
        ceremonyTime: ceremonyTime.isNotEmpty ? ceremonyTime : null,
        ceremonyAddress: address,
        notes: notes.isNotEmpty ? notes : null,
        gifts: gifts.isNotEmpty ? gifts : null,
        deposit: deposit,
        totalPrice: totalPrice,
        rawText: text,
      );

      return ParseResult.success(data);
    } catch (e) {
      return ParseResult.failure('Lỗi phân tích Format 1: ${e.toString()}');
    }
  }

  /// Parse Format 2: Tab-separated table with sequence number
  /// Format: SeqNum | Staff | Customer | Location | CeremonyType | OrderDate | CeremonyDate | Time | Address | Phone | Notes | Price
  static ParseResult _parseFormat2(String text) {
    try {
      // Split by tabs
      final fields = text.split('\t');
      
      if (fields.length < 11) {
        return ParseResult.failure(
          'Thiếu cột dữ liệu. Cần ít nhất 11 cột, có ${fields.length} cột.'
        );
      }

      // Extract fields by position
      // 0: Sequence number - skip
      // 1: Staff code - skip
      // 2: Customer name
      final rawCustomer = _cleanField(fields[2]);
      final customerName = _cleanCustomerName(rawCustomer);
      // 3: Location code - skip
      // 4: Ceremony type
      final ceremonyType = _cleanField(fields[4]);
      // 5: Order date - skip
      // 6: Ceremony date
      final dateStr = _cleanField(fields[6]);
      final ceremonyDate = _parseDate(dateStr);
      // 7: Time
      final rawTime = _cleanField(fields[7]);
      final ceremonyTime = _formatTime(rawTime);
      // 8: Address
      final address = _cleanField(fields[8]);
      // 9: Phone
      final rawPhone = _cleanField(fields[9]);
      final phoneNumber = _formatPhoneNumbers(rawPhone);
      // 10: Notes/Package details
      final rawNotes = _cleanField(fields[10]);
      // 11: Price (if exists)
      final priceStr = fields.length > 11 ? _cleanField(fields[11]) : '';
      final totalPrice = _parsePrice(priceStr);

      // Extract package name from notes
      final packageName = _extractPackageName(rawNotes);
      
      // Clean notes
      final notes = _cleanNotes(rawNotes);

      // Extract deposit from notes
      final deposit = _extractDeposit(rawNotes);

      // Extract gifts
      final gifts = _extractGifts(rawNotes);

      // Validate
      if (customerName.isEmpty) {
        return ParseResult.failure('Không tìm thấy tên khách hàng');
      }
      if (ceremonyDate == null) {
        return ParseResult.failure('Không tìm thấy ngày cúng hợp lệ. Ngày: "$dateStr"');
      }
      if (totalPrice == 0) {
        return ParseResult.failure('Không tìm thấy giá tiền');
      }

      // Create ParsedOrderData
      final data = ParsedOrderData(
        customerName: customerName,
        phoneNumber: phoneNumber,
        ceremonyType: ceremonyType,
        packageName: packageName,
        ceremonyDate: ceremonyDate,
        ceremonyTime: ceremonyTime.isNotEmpty ? ceremonyTime : null,
        ceremonyAddress: address,
        notes: notes.isNotEmpty ? notes : null,
        gifts: gifts.isNotEmpty ? gifts : null,
        deposit: deposit,
        totalPrice: totalPrice,
        rawText: text,
      );

      return ParseResult.success(data);
    } catch (e) {
      return ParseResult.failure('Lỗi phân tích Format 2: ${e.toString()}');
    }
  }

  /// Parse Format 3: Tab-separated WITHOUT sequence number
  /// Format: Staff | Customer | Seller | CeremonyType | OrderDate | CeremonyDate | Time | Address | Phone | Notes | Price
  /// Example: PT 2 Minh	chị An mctg	Mai	THÔI NÔI BÉ TRAI	06/02/2026	08/02/2026	9h cúng:00	Địa chỉ	SĐT	Notes	2,670,000
  /// 
  /// Extracted info:
  /// - Khách hàng: chị An (cleaned from "chị An mctg")
  /// - Liên hệ: 0900000001 - 0900000002
  /// - Mẫu cúng: THÔI NÔI BÉ TRAI
  /// - Gói cúng: Gói 3 (extracted from notes)
  /// - Ngày cúng: 08/02/2026
  /// - Giờ cúng: 9:00 A.M
  /// - Địa chỉ: full address
  /// - Note: full notes
  /// - Giá: 2,670,000
  /// - Tiền cọc: extracted from notes
  static ParseResult _parseFormat3(String text) {
    try {
      // Split by tabs
      final fields = text.split('\t');
      
      if (fields.length < 10) {
        return ParseResult.failure(
          'Thiếu cột dữ liệu Format 3. Cần ít nhất 10 cột, có ${fields.length} cột.'
        );
      }

      // Extract fields by position (0-indexed)
      // 0: Staff code (PT 2 Minh) - Shipper, skip
      // 1: Customer name - CLEAN IT
      final rawCustomer = _cleanField(fields[1]);
      final customerName = _cleanCustomerName(rawCustomer);
      // 2: Seller (Mai) - skip
      // 3: Ceremony type (THÔI NÔI BÉ TRAI)
      final ceremonyType = _cleanField(fields[3]);
      // 4: Order date - skip
      // 5: Ceremony date
      final dateStr = _cleanField(fields[5]);
      final ceremonyDate = _parseDate(dateStr);
      // 6: Time (may contain "cúng" or other text)
      final rawTime = _cleanField(fields[6]);
      final ceremonyTime = _formatTime(rawTime);
      // 7: Address
      final address = _cleanField(fields[7]);
      // 8: Phone (may contain "và" or multiple numbers)
      final rawPhone = _cleanField(fields[8]);
      final phoneNumber = _formatPhoneNumbers(rawPhone);
      // 9: Notes/Package details
      final rawNotes = _cleanField(fields[9]);
      // 10: Price (if exists)
      final priceStr = fields.length > 10 ? _cleanField(fields[10]) : '';
      final totalPrice = _parsePrice(priceStr);

      // Extract package name from notes or ceremony type
      final packageName = _extractPackageName(rawNotes);
      
      // Clean notes
      final notes = _cleanNotes(rawNotes);

      // Extract deposit from notes
      final deposit = _extractDeposit(rawNotes);

      // Extract gifts from notes
      final gifts = _extractGifts(rawNotes);

      // Validate required fields
      if (customerName.isEmpty) {
        return ParseResult.failure('Không tìm thấy tên khách hàng (cột 2)');
      }
      if (ceremonyDate == null) {
        return ParseResult.failure('Không tìm thấy ngày cúng hợp lệ. Ngày: "$dateStr"');
      }
      if (totalPrice == 0) {
        return ParseResult.failure('Không tìm thấy giá tiền (cột cuối)');
      }

      // Create ParsedOrderData
      final data = ParsedOrderData(
        customerName: customerName,
        phoneNumber: phoneNumber,
        ceremonyType: ceremonyType,
        packageName: packageName,
        ceremonyDate: ceremonyDate,
        ceremonyTime: ceremonyTime.isNotEmpty ? ceremonyTime : null,
        ceremonyAddress: address,
        notes: notes.isNotEmpty ? notes : null,
        gifts: gifts.isNotEmpty ? gifts : null,
        deposit: deposit,
        totalPrice: totalPrice,
        rawText: text,
      );

      return ParseResult.success(data);
    } catch (e) {
      return ParseResult.failure('Lỗi phân tích Format 3: ${e.toString()}');
    }
  }

  // ===========================================================================
  // HELPER FUNCTIONS
  // ===========================================================================

  /// Clean customer name: remove suffixes like "mctg", "mcn", "nĐT", etc.
  /// "chị An mctg" -> "chị An"
  /// "Anh Nam - nĐT" -> "a Nam"
  static String _cleanCustomerName(String rawName) {
    if (rawName.isEmpty) return '';
    
    var name = rawName
        // Remove common suffixes
        .replaceAll(RegExp(r'\s*[-/]\s*n?[ĐD]T\s*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+mctg\s*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+mcn\s*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+mc\s*$', caseSensitive: false), '')
        // Normalize prefixes
        .replaceAll(RegExp(r'^Anh\s+', caseSensitive: false), 'a ')
        .replaceAll(RegExp(r'^Chị\s+', caseSensitive: false), 'chị ')
        .replaceAll(RegExp(r'^Cô\s+', caseSensitive: false), 'cô ')
        .replaceAll(RegExp(r'^Chú\s+', caseSensitive: false), 'chú ')
        .replaceAll(RegExp(r'^Bác\s+', caseSensitive: false), 'bác ')
        .trim();
    
    return name;
  }

  /// Format phone numbers: "0900000001 và 0900000002" -> "0900000001 - 0900000002"
  /// "0900000003 0900000004 Nước" -> "0900000003 - 0900000004"
  static String _formatPhoneNumbers(String rawPhone) {
    if (rawPhone.isEmpty) return '';
    
    // Extract all phone numbers (10-11 digits starting with 0)
    final phoneRegex = RegExp(r'0\d{9,10}');
    final matches = phoneRegex.allMatches(rawPhone);
    
    if (matches.isEmpty) {
      // Return cleaned version if no pattern matched
      return rawPhone.replaceAll(RegExp(r'[^\d\s]'), '').trim();
    }
    
    final phones = matches.map((m) => m.group(0)!).toList();
    return phones.join(' - ');
  }

  /// Format time: "9h cúng:00" -> "9:00 A.M", "11h cúng" -> "11:00 A.M"
  static String _formatTime(String rawTime) {
    if (rawTime.isEmpty) return '';
    
    // Remove common words
    var time = rawTime
        .replaceAll(RegExp(r'cúng', caseSensitive: false), '')
        .replaceAll(RegExp(r'sáng', caseSensitive: false), '')
        .replaceAll(RegExp(r'chiều', caseSensitive: false), '')
        .replaceAll(RegExp(r'tối', caseSensitive: false), '')
        .replaceAll(RegExp(r'có mặt', caseSensitive: false), '')
        .trim();
    
    // Try to extract hour:minute pattern
    final timeMatch = RegExp(r'(\d{1,2})\s*[hH:]\s*(\d{0,2})').firstMatch(time);
    if (timeMatch != null) {
      final hour = int.tryParse(timeMatch.group(1) ?? '0') ?? 0;
      final minuteStr = timeMatch.group(2) ?? '00';
      final minute = minuteStr.isEmpty ? '00' : minuteStr.padLeft(2, '0');
      
      // Determine AM/PM
      final period = hour >= 12 ? 'P.M' : 'A.M';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      
      return '$displayHour:$minute $period';
    }
    
    // Try just hour
    final hourMatch = RegExp(r'(\d{1,2})').firstMatch(time);
    if (hourMatch != null) {
      final hour = int.tryParse(hourMatch.group(1) ?? '0') ?? 0;
      final period = hour >= 12 ? 'P.M' : 'A.M';
      final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
      return '$displayHour:00 $period';
    }
    
    return time;
  }

  /// Extract package name from notes: "Gói 3 NHƯ HÌNH..." -> "Gói 3"
  static String? _extractPackageName(String notes) {
    if (notes.isEmpty) return null;
    
    final packageMatch = RegExp(
      r'Gói\s*(\d+)',
      caseSensitive: false,
    ).firstMatch(notes);
    
    if (packageMatch != null) {
      return 'Gói ${packageMatch.group(1)}';
    }
    
    return null;
  }

  /// Extract deposit from notes: "đã cọc 500k" -> 500000
  static int _extractDeposit(String notes) {
    if (notes.isEmpty) return 0;
    
    final depositMatch = RegExp(
      r'(?:ĐÃ\s*)?CỌC\s*(\d+)\s*K?',
      caseSensitive: false,
    ).firstMatch(notes);
    
    if (depositMatch != null) {
      var deposit = int.tryParse(depositMatch.group(1) ?? '0') ?? 0;
      if (deposit < 1000) {
        deposit *= 1000; // Convert K to VND
      }
      return deposit;
    }
    
    return 0;
  }

  /// Extract gifts from notes
  static String _extractGifts(String notes) {
    if (notes.isEmpty) return '';
    
    final giftsMatch = RegExp(
      r'[Tt][ặẶ][Nn][Gg]\s*[>:]*\s*(.+?)(?:\)|;|$)',
      caseSensitive: false,
    ).firstMatch(notes);
    
    if (giftsMatch != null) {
      return _cleanField(giftsMatch.group(1) ?? '');
    }
    
    return '';
  }

  /// Clean notes: remove deposit info suffix
  static String _cleanNotes(String rawNotes) {
    if (rawNotes.isEmpty) return '';
    
    // Just return as-is, keep full context
    return rawNotes
        .replaceAll(RegExp(r',\s*đã cọc\s*\d+k?\s*\)?', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Parse time string - legacy method, use _formatTime instead
  static String _parseTime(String rawTime) {
    return _formatTime(rawTime);
  }

  /// Clean a field: trim whitespace, remove extra spaces
  static String _cleanField(String value) {
    return value
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'^\s*;\s*|\s*;\s*$'), '');
  }

  /// Parse date string to DateTime
  static DateTime? _parseDate(String dateStr) {
    if (dateStr.isEmpty) return null;

    try {
      // Try different separators: /, -, .
      final parts = dateStr.split(RegExp(r'[/\-\.]'));
      
      if (parts.length != 3) return null;

      // Parse as dd/mm/yyyy (Vietnamese format)
      final day = int.tryParse(parts[0]) ?? 0;
      final month = int.tryParse(parts[1]) ?? 0;
      var year = int.tryParse(parts[2]) ?? 0;

      // Handle 2-digit year
      if (year < 100) {
        year += 2000;
      }

      // Validate
      if (month < 1 || month > 12) return null;
      if (day < 1 || day > 31) return null;

      return DateTime(year, month, day);
    } catch (e) {
      return null;
    }
  }

  /// Parse price string to int
  static int _parsePrice(String priceStr) {
    if (priceStr.isEmpty) return 0;

    try {
      final cleanPrice = priceStr.replaceAll(RegExp(r'[^\d]'), '');
      return int.tryParse(cleanPrice) ?? 0;
    } catch (e) {
      return 0;
    }
  }
}

/// Result of parsing operation
class ParseResult {
  final bool success;
  final ParsedOrderData? data;
  final String? errorMessage;

  ParseResult._({
    required this.success,
    this.data,
    this.errorMessage,
  });

  /// Create successful result
  factory ParseResult.success(ParsedOrderData data) {
    return ParseResult._(success: true, data: data);
  }

  /// Create failure result
  factory ParseResult.failure(String message) {
    return ParseResult._(success: false, errorMessage: message);
  }
}
