/// Ngày dạng dd/mm/yyyy.
String formatDate(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

String _two(int value) => value.toString().padLeft(2, '0');

/// Ngày giờ Việt Nam "dd/mm/yyyy · HH:mm", đổi tường minh sang +7 để không phụ thuộc múi giờ máy.
String formatVnDateTime(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  return '${_two(vn.day)}/${_two(vn.month)}/${vn.year} · ${_two(vn.hour)}:${_two(vn.minute)}';
}

/// Ngày Việt Nam "dd/mm/yyyy".
String formatVnDate(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  return '${_two(vn.day)}/${_two(vn.month)}/${vn.year}';
}
