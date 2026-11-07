/// Giá trị tiền VND lưu bằng số nguyên.
abstract final class Vnd {
  static int? parse(String? value) {
    if (value == null) return null;
    final text = value.trim();
    if (text.startsWith('-') || !RegExp(r'^\d[\d.,\s]*(?:đ|vnd)?$', caseSensitive: false).hasMatch(text)) return null;
    return int.tryParse(text.replaceAll(RegExp(r'\D'), ''));
  }

  static int depositFromNote(String? note) {
    if (note == null || note.isEmpty) return 0;
    final match = RegExp(r'(?:đã\s*)?cọc\s*(\d[\d.,]*)\s*([kK]?)', caseSensitive: false).firstMatch(note);
    if (match == null) return 0;
    final amount = parse(match.group(1)) ?? 0;
    return match.group(2)!.isNotEmpty ? amount * 1000 : amount;
  }

  static String format(int amount) {
    final digits = amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => '.');
    return '$digitsđ';
  }
}
