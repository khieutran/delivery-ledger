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
    final note = cell(10);
    final draft = OrderDraft(
      customerName: cell(2),
      phones: RegExp(r'0\d{9}').allMatches(cell(9)).map((match) => match.group(0)!).toList(),
      district: Districts.normalize(cell(3)),
      address: cell(8),
      templateName: cell(4),
      orderDate: _date(cells.length > 5 ? cells[5] : null),
      ceremonyDate: _date(cells.length > 6 ? cells[6] : null),
      ceremonyTime: OrderTextParser.parseTime(cell(7)),
      packageName: _packageName(note),
      priceVnd: _price(cells.length > 11 ? cells[11] : null),
      depositVnd: Vnd.depositFromNote(note),
      note: note,
      staffLabel: cell(1),
    );
    final checked = evaluate(draft, rowNumber: rowNumber);
    final key = draft.ceremonyDate == null || draft.phones.isEmpty
        ? null
        : '${draft.phones.first}|${draft.ceremonyDate!.toIso8601String()}';
    return OrderTableRow(
      rowNumber: rowNumber,
      draft: draft,
      errors: [if (cells.length < 12) 'Thiếu cột dữ liệu', ...checked.errors],
      warnings: checked.warnings,
      isDuplicate: key != null && !_seen.add(key),
      unknownPackage: checked.unknownPackage,
      unknownTemplate: checked.unknownTemplate,
      priceDifferenceVnd: checked.priceDifferenceVnd,
    );
  }

  /// Kiểm tra một đơn đã đọc hoặc đã sửa tay. Không xét trùng.
  OrderTableRow evaluate(OrderDraft draft, {required int rowNumber}) {
    final errors = <String>[];
    final warnings = <String>[];
    if (draft.customerName.trim().isEmpty) errors.add('Thiếu khách hàng');
    if (draft.district == 'Chưa rõ') warnings.add('Chưa rõ quận/huyện');
    if (draft.templateName.trim().isEmpty) warnings.add('Thiếu mẫu cúng');
    final ceremonyDate = draft.ceremonyDate;
    if (ceremonyDate == null) errors.add('Thiếu ngày cúng hoặc ngày không hợp lệ');
    if (ceremonyDate != null && ceremonyDate.isBefore(DateTime(now.year, now.month, now.day))) {
      warnings.add('Ngày cúng đã qua');
    }
    if (draft.ceremonyTime == null) warnings.add('Giờ không đọc được');
    if (draft.address.trim().isEmpty) errors.add('Thiếu địa chỉ');
    if (draft.phones.isEmpty) errors.add('Thiếu số điện thoại hợp lệ');
    final price = draft.priceVnd;
    if (price == null) errors.add('Thiếu giá hoặc giá không đọc được');
    if (price != null && draft.depositVnd > price) errors.add('Tiền cọc lớn hơn giá');
    final packageName = draft.packageName;
    final knownPrice = packagePrices.entries
        .where((entry) => entry.key.toLowerCase() == packageName?.toLowerCase())
        .firstOrNull
        ?.value;
    final unknownPackage = packageName != null && knownPrice == null;
    final template = draft.templateName.trim();
    final unknownTemplate =
        template.isNotEmpty && !templateNames.any((name) => name.toLowerCase() == template.toLowerCase());
    if (unknownPackage) warnings.add('Gói chưa có trong danh mục');
    if (unknownTemplate) warnings.add('Mẫu chưa có trong danh mục');
    if (knownPrice != null && price != null && knownPrice != price) warnings.add('Giá khác bảng giá hiện hành');
    return OrderTableRow(
      rowNumber: rowNumber,
      draft: draft,
      errors: errors,
      warnings: warnings,
      isDuplicate: false,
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
