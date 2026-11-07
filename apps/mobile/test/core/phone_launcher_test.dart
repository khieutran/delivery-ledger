import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/core/utils/phone_launcher.dart';

void main() {
  test('lấy số đầu tiên và bỏ ký tự thừa', () {
    expect(PhoneLauncher.firstNumber('0900000001 - 0900000002'), '0900000001');
    expect(PhoneLauncher.firstNumber('090 000.0001'), '0900000001');
    expect(PhoneLauncher.firstNumber('không có'), isNull);
  });
}
