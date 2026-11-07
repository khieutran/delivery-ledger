import 'order_draft.dart';
import 'vnd.dart';

/// Đọc nội dung tin nhắn xác nhận đơn hàng.
class OrderTextParser {
  OrderTextParser._();

  static ParseResult parse(String rawText) {
    try {
      final text = rawText.trim();

      if (text.isEmpty) {
        return ParseResult.failure('Văn bản trống');
      }

      if (_isFormat1(text)) {
        return _parseFormat1(text);
      } else if (_isFormat2(text)) {
        return _parseFormat2(text);
      } else if (_isFormat3(text)) {
        return _parseFormat3(text);
      } else {
        final result1 = _parseFormat1(text);
        if (result1.success) return result1;

        final result2 = _parseFormat2(text);
        if (result2.success) return result2;

        final result3 = _parseFormat3(text);
        if (result3.success) return result3;

        return ParseResult.failure(
          'Không nhận dạng được định dạng văn bản. '
          'Vui lòng kiểm tra lại định dạng đơn hàng.',
        );
      }
    } catch (e) {
      return ParseResult.failure('Lỗi phân tích: ${e.toString()}');
    }
  }

  static bool _isFormat1(String text) {
    final hasName = text.contains(RegExp(r'Name\s*:', caseSensitive: false));
    final hasDate = text.contains(RegExp(r'Date\s*:', caseSensitive: false));
    final hasPrice = text.contains(RegExp(r'Giá\s*:', caseSensitive: false));

    return hasName || (hasDate && hasPrice);
  }

  static bool _isFormat2(String text) {
    final hasTab = text.contains('\t');
    final startsWithNumber = RegExp(r'^\d+\s*\t').hasMatch(text);

    return hasTab && startsWithNumber;
  }

  static bool _isFormat3(String text) {
    final hasTab = text.contains('\t');
    final startsWithCode = RegExp(r'^[A-Za-z]+\s*\d*\s+\w+\s*\t').hasMatch(text);
    final fields = text.split('\t');
    final hasEnoughFields = fields.length >= 10;

    return hasTab && (startsWithCode || hasEnoughFields) && !_isFormat2(text);
  }

  static ParseResult _parseFormat1(String text) {
    try {
      final nameMatch = RegExp(r'Name\s*:\s*([^;]+)', caseSensitive: false).firstMatch(text);
      final rawName = _cleanField(nameMatch?.group(1) ?? '');
      final customerName = _cleanCustomerName(rawName);

      final mcMatch = RegExp(r'MC\s*:\s*([^;]+)', caseSensitive: false).firstMatch(text);
      final ceremonyType = _cleanField(mcMatch?.group(1) ?? '');

      final dateMatch = RegExp(
        r'Date\s*:\s*(\d{1,2}[/\-\.]\d{1,2}[/\-\.]\d{2,4})',
        caseSensitive: false,
      ).firstMatch(text);
      final dateStr = dateMatch?.group(1) ?? '';
      final ceremonyDate = _parseDate(dateStr);

      final timeMatch = RegExp(r'Time\s*:\s*([^;]+)', caseSensitive: false).firstMatch(text);
      final rawTime = _cleanField(timeMatch?.group(1) ?? '');
      final ceremonyTime = _formatTime(rawTime);

      final addMatch = RegExp(r'Add\s*:\s*([^;]+)', caseSensitive: false).firstMatch(text);
      final address = _cleanField(addMatch?.group(1) ?? '');

      final phoneMatch = RegExp(r'SĐT\s*:\s*([^;]+)', caseSensitive: false).firstMatch(text);
      final rawPhone = _cleanField(phoneMatch?.group(1) ?? '');
      final phoneNumber = _formatPhoneNumbers(rawPhone);

      final noteMatch = RegExp(r'Note\s*:\s*([^;]+)', caseSensitive: false).firstMatch(text);
      final rawNotes = _cleanField(noteMatch?.group(1) ?? '');

      final packageName = _extractPackageName(rawNotes);

      final notes = _cleanNotes(rawNotes);

      final priceMatch = RegExp(r'Giá\s*:\s*([\d\.,]+)', caseSensitive: false).firstMatch(text);
      final priceStr = priceMatch?.group(1) ?? '';
      final totalPrice = Vnd.parse(priceStr) ?? 0;

      final deposit = Vnd.depositFromNote(rawNotes);

      final gifts = _extractGifts(rawNotes);

      if (customerName.isEmpty) {
        return ParseResult.failure('Không tìm thấy tên khách hàng');
      }
      if (ceremonyDate == null) {
        return ParseResult.failure('Không tìm thấy ngày cúng hợp lệ');
      }
      if (totalPrice == 0) {
        return ParseResult.failure('Không tìm thấy giá tiền');
      }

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

  static ParseResult _parseFormat2(String text) {
    try {
      final fields = text.split('\t');

      if (fields.length < 11) {
        return ParseResult.failure('Thiếu cột dữ liệu. Cần ít nhất 11 cột, có ${fields.length} cột.');
      }

      final rawCustomer = _cleanField(fields[2]);
      final customerName = _cleanCustomerName(rawCustomer);
      final ceremonyType = _cleanField(fields[4]);
      final dateStr = _cleanField(fields[6]);
      final ceremonyDate = _parseDate(dateStr);
      final rawTime = _cleanField(fields[7]);
      final ceremonyTime = _formatTime(rawTime);
      final address = _cleanField(fields[8]);
      final rawPhone = _cleanField(fields[9]);
      final phoneNumber = _formatPhoneNumbers(rawPhone);
      final rawNotes = _cleanField(fields[10]);
      final priceStr = fields.length > 11 ? _cleanField(fields[11]) : '';
      final totalPrice = Vnd.parse(priceStr) ?? 0;

      final packageName = _extractPackageName(rawNotes);

      final notes = _cleanNotes(rawNotes);

      final deposit = Vnd.depositFromNote(rawNotes);

      final gifts = _extractGifts(rawNotes);

      if (customerName.isEmpty) {
        return ParseResult.failure('Không tìm thấy tên khách hàng');
      }
      if (ceremonyDate == null) {
        return ParseResult.failure('Không tìm thấy ngày cúng hợp lệ. Ngày: "$dateStr"');
      }
      if (totalPrice == 0) {
        return ParseResult.failure('Không tìm thấy giá tiền');
      }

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

  static ParseResult _parseFormat3(String text) {
    try {
      final fields = text.split('\t');

      if (fields.length < 10) {
        return ParseResult.failure('Thiếu cột dữ liệu Format 3. Cần ít nhất 10 cột, có ${fields.length} cột.');
      }

      final rawCustomer = _cleanField(fields[1]);
      final customerName = _cleanCustomerName(rawCustomer);
      final ceremonyType = _cleanField(fields[3]);
      final dateStr = _cleanField(fields[5]);
      final ceremonyDate = _parseDate(dateStr);
      final rawTime = _cleanField(fields[6]);
      final ceremonyTime = _formatTime(rawTime);
      final address = _cleanField(fields[7]);
      final rawPhone = _cleanField(fields[8]);
      final phoneNumber = _formatPhoneNumbers(rawPhone);
      final rawNotes = _cleanField(fields[9]);
      final priceStr = fields.length > 10 ? _cleanField(fields[10]) : '';
      final totalPrice = Vnd.parse(priceStr) ?? 0;

      final packageName = _extractPackageName(rawNotes);

      final notes = _cleanNotes(rawNotes);

      final deposit = Vnd.depositFromNote(rawNotes);

      final gifts = _extractGifts(rawNotes);

      if (customerName.isEmpty) {
        return ParseResult.failure('Không tìm thấy tên khách hàng (cột 2)');
      }
      if (ceremonyDate == null) {
        return ParseResult.failure('Không tìm thấy ngày cúng hợp lệ. Ngày: "$dateStr"');
      }
      if (totalPrice == 0) {
        return ParseResult.failure('Không tìm thấy giá tiền (cột cuối)');
      }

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

  static String _cleanCustomerName(String rawName) {
    if (rawName.isEmpty) return '';

    var name = rawName
        .replaceAll(RegExp(r'\s*[-/]\s*n?[ĐD]T\s*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+mctg\s*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+mcn\s*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+mc\s*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'^Anh\s+', caseSensitive: false), 'a ')
        .replaceAll(RegExp(r'^Chị\s+', caseSensitive: false), 'chị ')
        .replaceAll(RegExp(r'^Cô\s+', caseSensitive: false), 'cô ')
        .replaceAll(RegExp(r'^Chú\s+', caseSensitive: false), 'chú ')
        .replaceAll(RegExp(r'^Bác\s+', caseSensitive: false), 'bác ')
        .trim();

    return name;
  }

  static String _formatPhoneNumbers(String rawPhone) {
    if (rawPhone.isEmpty) return '';

    final phoneRegex = RegExp(r'0\d{9,10}');
    final matches = phoneRegex.allMatches(rawPhone);

    if (matches.isEmpty) {
      return rawPhone.replaceAll(RegExp(r'[^\d\s]'), '').trim();
    }

    final phones = matches.map((m) => m.group(0)!).toList();
    return phones.join(' - ');
  }

  static String? parseTime(String rawTime) {
    final text = rawTime.trim();
    final match = RegExp(r'(?:^|\s)(\d{1,2})\s*[hH:]\s*(\d{0,2})(?!\d)').firstMatch(text);
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!.isEmpty ? '0' : match.group(2)!);
    if (minute == null || minute > 59) return null;
    final isPm = RegExp(r'chiều|tối|pm|p\.m', caseSensitive: false).hasMatch(text);
    final isAm = RegExp(r'sáng|am|a\.m', caseSensitive: false).hasMatch(text);
    if (hour > 23 || (isPm || isAm) && (hour < 1 || hour > 12)) return null;
    if (isPm && hour < 12) hour += 12;
    if (isAm && hour == 12) hour = 0;
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  static String _formatTime(String rawTime) {
    final normalized = parseTime(rawTime);
    if (normalized == null) return '';
    final hour = int.parse(normalized.substring(0, 2));
    final minute = normalized.substring(3);
    final period = hour >= 12 ? 'P.M' : 'A.M';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:$minute $period';
  }

  static String? _extractPackageName(String notes) {
    final match = RegExp(r'Gói\s+([^,;()]+)', caseSensitive: false).firstMatch(notes);
    return match?.group(0)?.trim();
  }

  static String _extractGifts(String notes) {
    if (notes.isEmpty) return '';

    final giftsMatch = RegExp(r'[Tt][ặẶ][Nn][Gg]\s*[>:]*\s*(.+?)(?:\)|;|$)', caseSensitive: false).firstMatch(notes);

    if (giftsMatch != null) {
      return _cleanField(giftsMatch.group(1) ?? '');
    }

    return '';
  }

  static String _cleanNotes(String rawNotes) {
    if (rawNotes.isEmpty) return '';

    return rawNotes
        .replaceAll(RegExp(r',\s*đã cọc\s*\d+k?\s*\)?', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _cleanField(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ').replaceAll(RegExp(r'^\s*;\s*|\s*;\s*$'), '');
  }

  static DateTime? _parseDate(String dateStr) {
    if (dateStr.isEmpty) return null;

    try {
      final parts = dateStr.split(RegExp(r'[/\-\.]'));

      if (parts.length != 3) return null;

      final day = int.tryParse(parts[0]) ?? 0;
      final month = int.tryParse(parts[1]) ?? 0;
      var year = int.tryParse(parts[2]) ?? 0;

      if (year < 100) {
        year += 2000;
      }

      if (month < 1 || month > 12) return null;
      if (day < 1 || day > 31) return null;

      return DateTime(year, month, day);
    } catch (e) {
      return null;
    }
  }
}

class ParseResult {
  final bool success;
  final ParsedOrderData? data;
  final String? errorMessage;

  ParseResult._({required this.success, this.data, this.errorMessage});

  factory ParseResult.success(ParsedOrderData data) {
    return ParseResult._(success: true, data: data);
  }

  factory ParseResult.failure(String message) {
    return ParseResult._(success: false, errorMessage: message);
  }
}
