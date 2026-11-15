import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  test('bỏ dấu tiếng Việt và về chữ thường để tìm không phân biệt dấu', () {
    expect(foldVietnamese('Cúng xe mới'), 'cung xe moi');
    expect(foldVietnamese('ĐẦY THÁNG bé gái'), 'day thang be gai');
    expect(foldVietnamese('Thôi nôi'), 'thoi noi');
    expect(foldVietnamese('Khai trương'), 'khai truong');
  });

  test('gộp khoảng trắng thừa, chuỗi rỗng giữ rỗng', () {
    expect(foldVietnamese('  Gói   Xe  '), 'goi xe');
    expect(foldVietnamese(''), '');
  });

  test('chuỗi đã bỏ dấu khớp với tên có dấu', () {
    expect(foldVietnamese('Cúng xe mới').contains(foldVietnamese('xe')), isTrue);
    expect(foldVietnamese('Thần tài').contains(foldVietnamese('than tai')), isTrue);
  });
}
