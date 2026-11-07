/// Quận/huyện cũ của TP.HCM dùng cho đơn hàng.
///
/// Tên không nhận ra luôn ra "Chưa rõ". "Khác" chỉ có khi được ghi hoặc chọn rõ ràng.
abstract final class Districts {
  static const all = <String>[
    'Quận 1',
    'Quận 3',
    'Quận 4',
    'Quận 5',
    'Quận 6',
    'Quận 7',
    'Quận 8',
    'Quận 10',
    'Quận 11',
    'Quận 12',
    'Bình Thạnh',
    'Gò Vấp',
    'Phú Nhuận',
    'Tân Bình',
    'Tân Phú',
    'Bình Tân',
    'Thủ Đức',
    'Bình Chánh',
    'Hóc Môn',
    'Củ Chi',
    'Nhà Bè',
    'Cần Giờ',
    'Khác',
    'Chưa rõ',
  ];

  static String normalize(String? input) {
    final key = _key(input ?? '');
    if (key.isEmpty) return 'Chưa rõ';
    if (key == '2' || key == '9') return 'Thủ Đức';
    for (final district in all) {
      if (_key(district) == key) return district;
    }
    return 'Chưa rõ';
  }

  static String _key(String input) {
    var text = input.toLowerCase().trim().replaceAll('đ', 'd');
    const accented = 'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹ';
    const plain = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyy';
    for (var i = 0; i < accented.length; i++) {
      text = text.replaceAll(accented[i], plain[i]);
    }
    text = text.replaceFirst(RegExp(r'^(quan|q|huyen|h|thanh pho|tp)\s*\.?\s*'), '');
    return text.replaceAll(RegExp(r'[^a-z0-9]'), '');
  }
}
