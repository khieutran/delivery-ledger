/// Bỏ dấu tiếng Việt, về chữ thường và gộp khoảng trắng, để tìm theo tên không phân biệt dấu
/// (ví dụ gõ "xe" tìm ra "Cúng xe mới").
String foldVietnamese(String text) {
  final buffer = StringBuffer();
  for (final rune in text.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    buffer.write(_base[char] ?? char);
  }
  return buffer.toString().trim().replaceAll(RegExp(r'\s+'), ' ');
}

const _groups = {
  'a': 'àáạảãâầấậẩẫăằắặẳẵ',
  'e': 'èéẹẻẽêềếệểễ',
  'i': 'ìíịỉĩ',
  'o': 'òóọỏõôồốộổỗơờớợởỡ',
  'u': 'ùúụủũưừứựửữ',
  'y': 'ỳýỵỷỹ',
  'd': 'đ',
};

final Map<String, String> _base = {
  for (final entry in _groups.entries)
    for (final rune in entry.value.runes) String.fromCharCode(rune): entry.key,
};
