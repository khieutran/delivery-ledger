import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  test('đọc đúng các dạng giá trong FR-003', () {
    for (final price in ['1.990.000 đ', '1990000đ', '1,990,000']) {
      expect(Vnd.parse(price), 1990000, reason: price);
    }
    expect(Vnd.parse('999.000đ'), 999000);
    expect(Vnd.parse('không rõ'), isNull);
    expect(Vnd.parse('-1.000đ'), isNull);
  });

  test('đọc tiền cọc từ ghi chú của dòng mẫu', () {
    expect(Vnd.depositFromNote('Gói 1, đã cọc 500k, thêm 1 dĩa xôi'), 500000);
    expect(Vnd.depositFromNote('Gói Đầy tháng cao cấp, cọc 200K'), 200000);
    expect(Vnd.depositFromNote('Gói Nhà mới, chưa cọc'), 0);
  });

  test('định dạng tiền giống phần còn lại của app', () {
    expect(Vnd.format(999000), '999.000đ');
    expect(Vnd.format(2450000), '2.450.000đ');
    expect(Vnd.format(0), '0đ');
  });
}
