import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run.dart';
import 'package:so_giao_hang/features/assigned_orders/data/track_meter.dart';

final _start = DateTime.utc(2026, 11, 11, 2);

/// Điểm cách gốc [meters] mét về phía bắc, ghi sau [seconds] giây.
RunPoint north(int seq, double meters, int seconds, {double accuracy = 5}) => RunPoint(
  seq: seq,
  lat: 10.77 + meters / 111195,
  lng: 106.70,
  accuracy: accuracy,
  recordedAt: _start.add(Duration(seconds: seconds)),
);

void main() {
  test('cộng đúng quãng đường đi thẳng 2 km, làm tròn tới 100 m', () {
    // Đi 2 km trong 6 phút, mỗi 20 giây một điểm.
    final points = [for (var i = 0; i <= 18; i++) north(i, i * 2000 / 18, i * 20)];
    final result = measureTrack(points);
    expect(result.meters, closeTo(2000, 5));
    expect(result.state, GpsState.ok);
    expect(formatKm(result.meters), '2,0 km');
  });

  test('bỏ điểm có độ chính xác kém hơn 50 m', () {
    final result = measureTrack([north(0, 0, 0), north(1, 900, 30, accuracy: 80), north(2, 300, 60)]);
    expect(result.meters, closeTo(300, 2));
  });

  test('bỏ điểm nhảy với tốc độ suy ra trên 120 km/h', () {
    // 2 km trong 10 giây là 720 km/h: điểm nhảy.
    final result = measureTrack([north(0, 0, 0), north(1, 2000, 10), north(2, 200, 40)]);
    expect(result.meters, closeTo(200, 2));
    expect(result.state, GpsState.ok);
  });

  test('khoảng trống trên 2 phút vẫn cộng đường thẳng hợp lệ nhưng gắn GAP', () {
    final result = measureTrack([north(0, 0, 0), north(1, 100, 20), north(2, 1100, 20 + 180)]);
    expect(result.meters, closeTo(1100, 3));
    expect(result.state, GpsState.gap);
  });

  test('đứng yên lâu (chờ đèn, chờ khách) không bị coi là GPS gián đoạn', () {
    // Máy chỉ ghi điểm khi đi được 10 m: đứng yên 3 phút thì không có điểm mới.
    final result = measureTrack([north(0, 0, 0), north(1, 15, 180), north(2, 515, 210)]);
    expect(result.meters, closeTo(515, 3));
    expect(result.state, GpsState.ok);
  });

  test('không có điểm hợp lệ thì không có km và trạng thái NONE', () {
    expect(measureTrack([]).meters, isNull);
    expect(measureTrack([]).state, GpsState.none);
    expect(measureTrack([north(0, 0, 0, accuracy: 99)]).state, GpsState.none);
  });

  test('một điểm hợp lệ thì 0 m', () {
    final result = measureTrack([north(0, 0, 0)]);
    expect(result.meters, 0);
    expect(result.state, GpsState.ok);
  });

  test('định dạng km một chữ số thập phân kiểu Việt Nam', () {
    expect(formatKm(3449), '3,4 km');
    expect(formatKm(3450), '3,5 km');
    expect(formatKm(0), '0,0 km');
    expect(formatKm(null), 'Không có GPS');
    expect(parseKm('2,5'), 2500);
    expect(parseKm('2.5'), 2500);
    expect(parseKm(' 12 '), 12000);
    expect(parseKm('abc'), isNull);
    expect(parseKm('-1'), isNull);
    expect(parseKm('501'), isNull);
  });

  test('đường cong được cộng theo từng đoạn', () {
    // Đi vòng một phần tư đường tròn bán kính 500 m.
    const radius = 500.0;
    final points = [
      for (var i = 0; i <= 30; i++)
        RunPoint(
          seq: i,
          lat: 10.77 + radius * sin(i * pi / 60) / 111195,
          lng: 106.70 + radius * (1 - cos(i * pi / 60)) / (111195 * cos(10.77 * pi / 180)),
          accuracy: 5,
          recordedAt: _start.add(Duration(seconds: i * 10)),
        ),
    ];
    expect(measureTrack(points).meters, closeTo(radius * pi / 2, 5));
  });
}
