import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

RouteStop stop(String code, String? time, {String address = ''}) =>
    RouteStop(id: code, code: code, address: address.isEmpty ? 'Nhà $code' : address, time: time);

void main() {
  test('chặng đầu đi từ công ty, chặng sau đi từ đơn ngay trước', () {
    final legs = routeLegs([stop('A', '09:00'), stop('B', '11:00'), stop('C', '15:00')], nearMinutes: 60);
    expect(legs.map((leg) => leg.from?.code), [null, 'A', 'B']);
    expect(legs.map((leg) => leg.to.code), ['A', 'B', 'C']);
    expect(legs.first.warning, isNull);
    expect(legs[1].gapMinutes, 120);
  });

  test('sát giờ khi cách nhau dưới ngưỡng, đúng ngưỡng thì không', () {
    final near = routeLegs([stop('A', '09:00'), stop('B', '09:40')], nearMinutes: 60);
    expect(near[1].warning, LegWarning.near);
    expect(near[1].gapMinutes, 40);
    final exact = routeLegs([stop('A', '09:00'), stop('B', '10:00')], nearMinutes: 60);
    expect(exact[1].warning, isNull);
  });

  test('đơn sau sớm hơn đơn trước là sai thứ tự giờ', () {
    final legs = routeLegs([stop('A', '14:00'), stop('B', '09:40')], nearMinutes: 60);
    expect(legs[1].warning, LegWarning.outOfOrder);
    expect(legs[1].gapMinutes, -260);
  });

  test('đơn không có giờ thì không cảnh báo', () {
    final legs = routeLegs([stop('A', '09:00'), stop('B', null), stop('C', '09:10')], nearMinutes: 60);
    expect(legs[1].warning, isNull);
    expect(legs[1].gapMinutes, isNull);
    expect(legs[2].warning, isNull);
  });

  test('cùng địa chỉ không phân biệt hoa thường và khoảng trắng thừa', () {
    final legs = routeLegs([
      stop('A', '09:00', address: '12 Đường Mẫu,  Quận 1'),
      stop('B', '09:30', address: ' 12 đường mẫu, quận 1 '),
    ], nearMinutes: 60);
    expect(legs[1].warning, LegWarning.sameAddress);
  });

  test('tuyến một đơn và tuyến trống', () {
    expect(routeLegs([stop('A', '09:00')], nearMinutes: 60), hasLength(1));
    expect(routeLegs([], nearMinutes: 60), isEmpty);
  });

  test('giờ sai định dạng coi như không có giờ', () {
    final legs = routeLegs([stop('A', '9h'), stop('B', '09:10')], nearMinutes: 60);
    expect(legs[1].warning, isNull);
  });

  test('nhãn chặng: từ công ty, cách bao lâu, sớm hơn khi sai thứ tự', () {
    final legs = routeLegs([stop('A', '09:00'), stop('B', '10:30'), stop('C', '09:00'), stop('D', null)], nearMinutes: 60);
    expect(legLabel(legs[0], companyName: 'Công ty Mẫu'), 'Từ Công ty Mẫu');
    expect(legLabel(legs[0], companyName: ' '), 'Từ công ty');
    expect(legLabel(legs[1], companyName: ''), 'Từ A · cách 90 phút');
    expect(legLabel(legs[2], companyName: ''), 'Từ B · sớm hơn 90 phút');
    expect(legLabel(legs[3], companyName: ''), 'Từ C');
  });
}
