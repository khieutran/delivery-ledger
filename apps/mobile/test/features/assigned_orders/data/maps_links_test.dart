import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/data/maps_links.dart';

void main() {
  const company = '1 Nguyễn Huệ, Quận 1';

  test('địa chỉ đơn có quận/huyện và thành phố', () {
    expect(mapsAddress('12 Lê Lợi', 'Quận 3'), '12 Lê Lợi, Quận 3, TP. Hồ Chí Minh');
    expect(mapsAddress('12 Lê Lợi', ''), '12 Lê Lợi, TP. Hồ Chí Minh');
  });

  test('chặng đầu đi từ công ty, chặng sau đi từ đơn trước', () {
    final first = legUri(origin: company, destination: 'A');
    expect(first.host, 'www.google.com');
    expect(first.path, '/maps/dir/');
    expect(first.queryParameters, {
      'api': '1',
      'origin': company,
      'destination': 'A',
      'travelmode': 'two-wheeler',
    });
    expect(legUri(origin: 'A', destination: 'B').queryParameters['origin'], 'A');
  });

  test('thiếu điểm đi thì bỏ hẳn tham số, Maps lấy vị trí hiện tại', () {
    final uri = legUri(origin: '', destination: 'A');
    expect(uri.queryParameters.containsKey('origin'), isFalse);
    expect(legUri(destination: 'A').queryParameters.containsKey('origin'), isFalse);
  });

  test('mã hóa tiếng Việt và dấu |', () {
    final uri = wholeRouteUris([company, 'Đường Số 1', 'Hẻm 2|3', 'Cuối'])!.single;
    final text = uri.toString();
    expect(text, isNot(contains('ễ')));
    expect(text, isNot(contains('|')));
    expect(uri.queryParameters['waypoints'], 'Đường Số 1|Hẻm 2/3');
    expect(uri.queryParameters['destination'], 'Cuối');
  });

  test('cả tuyến chia phần tối đa 8 điểm dừng, phần sau đi tiếp từ điểm đến phần trước', () {
    final points = [company, for (var i = 1; i <= 20; i++) 'Đơn $i'];
    final parts = wholeRouteUris(points)!;
    expect(parts, hasLength(3));
    final params = parts.map((uri) => uri.queryParameters).toList();
    expect(params[0]['origin'], company);
    expect(params[0]['waypoints']!.split('|'), [for (var i = 1; i <= 8; i++) 'Đơn $i']);
    expect(params[0]['destination'], 'Đơn 9');
    expect(params[1]['origin'], 'Đơn 9');
    expect(params[1]['destination'], 'Đơn 18');
    expect(params[2]['origin'], 'Đơn 18');
    expect(params[2]['waypoints']!.split('|'), ['Đơn 19']);
    expect(params[2]['destination'], 'Đơn 20');
  });

  test('tuyến ngắn một phần, không có điểm dừng thì không có tham số waypoints', () {
    final parts = wholeRouteUris([company, 'A'])!;
    expect(parts.single.queryParameters.containsKey('waypoints'), isFalse);
    expect(wholeRouteUris(['A']), isNull);
    expect(wholeRouteUris([]), isNull);
  });

  test('số điểm dừng mỗi phần chỉnh được', () {
    expect(wholeRouteUris([for (var i = 0; i < 9; i++) 'Đ$i'], maxWaypoints: 3), hasLength(2));
  });
}
