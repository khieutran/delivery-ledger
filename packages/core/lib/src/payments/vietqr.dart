/// Chuỗi mã VietQR (chuẩn EMVCo QR của NAPAS) để khách quét bằng app ngân hàng (specs/011 R5).
/// Tạo hoàn toàn trên máy, không cần mạng.
library;

String _tlv(String id, String value) => '$id${value.length.toString().padLeft(2, '0')}$value';

/// CRC-16/CCITT-FALSE (đa thức 0x1021, khởi đầu 0xFFFF), 4 chữ số hex in hoa.
String crc16Ccitt(String input) {
  var crc = 0xFFFF;
  for (final byte in input.codeUnits) {
    crc ^= byte << 8;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc & 0x8000) != 0 ? ((crc << 1) ^ 0x1021) & 0xFFFF : (crc << 1) & 0xFFFF;
    }
  }
  return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
}

const _accents = {
  'a': 'àáạảãâầấậẩẫăằắặẳẵ',
  'e': 'èéẹẻẽêềếệểễ',
  'i': 'ìíịỉĩ',
  'o': 'òóọỏõôồốộổỗơờớợởỡ',
  'u': 'ùúụủũưừứựửữ',
  'y': 'ỳýỵỷỹ',
  'd': 'đ',
};

/// Nội dung chuyển khoản: bỏ dấu, chỉ giữ chữ, số, khoảng trắng; tối đa 25 ký tự.
String vietQrContent(String text) {
  final buffer = StringBuffer();
  for (final char in text.split('')) {
    final lower = char.toLowerCase();
    var plain = char;
    for (final entry in _accents.entries) {
      if (entry.value.contains(lower)) {
        plain = char == lower ? entry.key : entry.key.toUpperCase();
        break;
      }
    }
    buffer.write(RegExp(r'[A-Za-z0-9 ]').hasMatch(plain) ? plain : ' ');
  }
  final cleaned = buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  return cleaned.length > 25 ? cleaned.substring(0, 25).trim() : cleaned;
}

/// Mã VietQR chuyển tiền tới tài khoản [account] của ngân hàng [bin]; [amountVnd] 0 là mã tĩnh.
String vietQrPayload({
  required String bin,
  required String account,
  required int amountVnd,
  required String content,
}) {
  if (!RegExp(r'^\d{6}$').hasMatch(bin)) throw ArgumentError.value(bin, 'bin', 'BIN gồm 6 chữ số');
  if (!RegExp(r'^\d{6,19}$').hasMatch(account)) throw ArgumentError.value(account, 'account', 'Số tài khoản 6–19 chữ số');
  if (amountVnd < 0) throw ArgumentError.value(amountVnd, 'amountVnd', 'Số tiền không âm');
  final merchant =
      _tlv('00', 'A000000727') + _tlv('01', _tlv('00', bin) + _tlv('01', account)) + _tlv('02', 'QRIBFTTA');
  final note = vietQrContent(content);
  final body = StringBuffer()
    ..write(_tlv('00', '01'))
    ..write(_tlv('01', amountVnd > 0 ? '12' : '11'))
    ..write(_tlv('38', merchant))
    ..write(_tlv('53', '704'));
  if (amountVnd > 0) body.write(_tlv('54', '$amountVnd'));
  body.write(_tlv('58', 'VN'));
  if (note.isNotEmpty) body.write(_tlv('62', _tlv('08', note)));
  body.write('6304');
  final text = body.toString();
  return '$text${crc16Ccitt(text)}';
}
