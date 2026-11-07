import 'districts.dart';
import 'order_draft.dart';
import 'order_text_parser.dart';
import 'vnd.dart';

/// Kết quả đọc một dòng bảng, gồm dữ liệu sửa được và trạng thái xem trước.
class OrderTableRow {
  const OrderTableRow({
    required this.rowNumber,
    required this.draft,
    required this.errors,
    required this.warnings,
    required this.isDuplicate,
    required this.unknownPackage,
    required this.unknownTemplate,
    required this.priceDifferenceVnd,
  });

  final int rowNumber;
  final OrderDraft draft;
  final List<String> errors;
  final List<String> warnings;
  final bool isDuplicate;
  final bool unknownPackage;
  final bool unknownTemplate;
  final int? priceDifferenceVnd;
  bool get isValid => errors.isEmpty;
  bool get selectedByDefault => isValid && !isDuplicate;
}

/// Giữ khóa trùng trong một lượt nhập file.
class OrderTableRowParser {
  OrderTableRowParser({required this.packagePrices, required this.templateNames, DateTime? now})
    : now = now ?? DateTime.now();

  final Map<String, int> packagePrices;
  final Set<String> templateNames;
  final DateTime now;
  final Set<String> _seen = {};

  OrderTableRow parse(List<Object?> cells, {required int rowNumber}) {
    String cell(int index) => index < cells.length ? (cells[index]?.toString() ?? '').trim() : '';
    final errors = <String>[];
    final warnings = <String>[];
    if (cells.length < 12) errors.add('Thiếu cột dữ liệu');
    final customer = cell(2);
    if (customer.isEmpty) errors.add('Thiếu khách hàng');
    final district = Districts.normalize(cell(3));
    if (district == 'Chưa rõ') warnings.add('Chưa rõ quận/huyện');
    final template = cell(4);
    if (template.isEmpty) warnings.add('Thiếu mẫu cúng');
    final orderDate = _date(cells.length > 5 ? cells[5] : null);
    final ceremonyDate = _date(cells.length > 6 ? cells[6] : null);
    if (ceremonyDate == null) errors.add('Thiếu ngày cúng hoặc ngày không hợp lệ');
    if (ceremonyDate != null && ceremonyDate.isBefore(DateTime(now.year, now.month, now.day))) {
      warnings.add('Ngày cúng đã qua');
    }
    final time = OrderTextParser.parseTime(cell(7));
    if (time == null) warnings.add('Giờ không đọc được');
    final address = cell(8);
    if (address.isEmpty) errors.add('Thiếu địa chỉ');
    final phones = RegExp(r'0\d{9}').allMatches(cell(9)).map((match) => match.group(0)!).toList();
    if (phones.isEmpty) errors.add('Thiếu số điện thoại hợp lệ');
    final note = cell(10);
    final packageName = _packageName(note);
    final price = _price(cells.length > 11 ? cells[11] : null);
    if (price == null) errors.add('Thiếu giá hoặc giá không đọc được');
    final deposit = Vnd.depositFromNote(note);
    if (price != null && deposit > price) errors.add('Tiền cọc lớn hơn giá');
    final knownPrice = packagePrices.entries
        .where((entry) => entry.key.toLowerCase() == packageName?.toLowerCase())
        .firstOrNull
        ?.value;
    final unknownPackage = packageName != null && knownPrice == null;
    final unknownTemplate =
        template.isNotEmpty && !templateNames.any((name) => name.toLowerCase() == template.toLowerCase());
    if (unknownPackage) warnings.add('Gói chưa có trong danh mục');
    if (unknownTemplate) warnings.add('Mẫu chưa có trong danh mục');
    if (knownPrice != null && price != null && knownPrice != price) warnings.add('Giá khác bảng giá hiện hành');

    final draft = OrderDraft(
      customerName: customer,
      phones: phones,
      district: district,
      address: address,
      templateName: template,
      orderDate: orderDate,
      ceremonyDate: ceremonyDate,
      ceremonyTime: time,
      packageName: packageName,
      priceVnd: price,
      depositVnd: deposit,
      note: note,
      staffLabel: cell(1),
    );
    final key = ceremonyDate == null || phones.isEmpty ? null : '${phones.first}|${ceremonyDate.toIso8601String()}';
    final duplicate = key != null && !_seen.add(key);
    return OrderTableRow(
      rowNumber: rowNumber,
      draft: draft,
      errors: errors,
      warnings: warnings,
      isDuplicate: duplicate,
      unknownPackage: unknownPackage,
      unknownTemplate: unknownTemplate,
      priceDifferenceVnd: knownPrice == null || price == null ? null : price - knownPrice,
    );
  }

  static int? _price(Object? value) {
    if (value is int) return value >= 0 ? value : null;
    if (value is double) return value >= 0 && value == value.roundToDouble() ? value.toInt() : null;
    return Vnd.parse(value?.toString());
  }

  static DateTime? _date(Object? value) {
    if (value is DateTime) return DateTime(value.year, value.month, value.day);
    if (value is num) return DateTime(1899, 12, 30).add(Duration(days: value.toInt()));
    final parts = (value?.toString().trim() ?? '').split(RegExp(r'[/.-]'));
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null || year < 100) return null;
    final date = DateTime(year, month, day);
    return date.year == year && date.month == month && date.day == day ? date : null;
  }

  static String? _packageName(String note) {
    final match = RegExp(r'Gói\s+([^,;()]+)', caseSensitive: false).firstMatch(note);
    return match?.group(0)?.trim();
  }
}
