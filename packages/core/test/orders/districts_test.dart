import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  final contract =
      jsonDecode(File('../../specs/005-order-intake/contracts/districts.json').readAsStringSync())
          as Map<String, dynamic>;

  test('danh sách khớp hợp đồng, không có tên thừa', () {
    expect(Districts.all, contract['districts']);
  });

  test('mọi tên đối chiếu cho đúng quận/huyện', () {
    final aliases = contract['aliases'] as Map<String, dynamic>;
    for (final entry in aliases.entries) {
      expect(Districts.normalize(entry.key), entry.value, reason: entry.key);
    }
  });

  test('tên chính thức giữ nguyên, tên lạ ra Chưa rõ', () {
    for (final district in Districts.all) {
      expect(Districts.normalize(district), district);
    }
    expect(Districts.normalize('Đà Lạt'), 'Chưa rõ');
    expect(Districts.normalize('Q.2'), 'Thủ Đức');
    expect(Districts.normalize('q 9'), 'Thủ Đức');
  });
}
