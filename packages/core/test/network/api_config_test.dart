import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  test('dùng địa chỉ mặc định khi không cấu hình', () {
    expect(ApiConfig.resolve(''), 'http://localhost:3000');
    expect(ApiConfig.resolve('   '), 'http://localhost:3000');
  });

  test('dùng địa chỉ được truyền vào', () {
    expect(ApiConfig.resolve('http://10.0.2.2:3000'), 'http://10.0.2.2:3000');
  });

  test('bỏ dấu / ở cuối', () {
    expect(ApiConfig.resolve('http://example.test:3000//'), 'http://example.test:3000');
  });
}
