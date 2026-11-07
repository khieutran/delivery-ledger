import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  test('giờ từ file mẫu và tin nhắn được đọc theo 24 giờ', () {
    expect(OrderTextParser.parseTime('2h chiều'), '14:00');
    expect(OrderTextParser.parseTime('3h chiều'), '15:00');
    expect(OrderTextParser.parseTime('9h cúng'), '09:00');
    expect(OrderTextParser.parseTime('10h30'), '10:30');
    expect(OrderTextParser.parseTime('16h'), '16:00');
    expect(OrderTextParser.parseTime('9:00'), '09:00');
    expect(OrderTextParser.parseTime('sai giờ'), isNull);
    expect(OrderTextParser.parseTime('25h'), isNull);
  });

  test('tin nhắn giữ dữ liệu app nhân viên và sửa giờ chiều', () {
    const message = '''XÁC NHẬN ĐƠN HÀNG
Name: chị Lan;
MC: ĐẦY THÁNG BÉ GÁI;
Date: 08/11/2026;
Time: 2h chiều;
Add: 162 Hẻm 12 Đường Mẫu D;
SĐT: 0900000101 - 0900000501;
Note: Gói 1, đã cọc 500k, thêm 1 dĩa xôi;
Giá: 999.000đ;''';
    final result = OrderTextParser.parse(message);
    expect(result.success, isTrue);
    expect(result.data!.ceremonyTime, '2:00 P.M');
    expect(result.data!.deposit, 500000);
    expect(result.data!.totalPrice, 999000);
    expect(result.data!.packageName, 'Gói 1');
  });
  test('lấy tên gói chữ từ ghi chú của file mẫu', () {
    const message = '''Name: chị Hồng;
MC: CÚNG MỤ BÉ TRAI;
Date: 10/11/2026;
Time: 8h;
Add: 118 Đường Số 1;
SĐT: 0900000103;
Note: Gói Mụ cao cấp, đã cọc 500k, giao trước 30 phút;
Giá: 2450000đ;''';
    expect(OrderTextParser.parse(message).data?.packageName, 'Gói Mụ cao cấp');
  });
}
