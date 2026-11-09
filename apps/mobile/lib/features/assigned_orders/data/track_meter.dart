import 'dart:math';

import 'run.dart';

/// Bỏ điểm có độ chính xác kém hơn mức này (mét).
const _maxAccuracy = 50.0;

/// Bỏ điểm mà tốc độ suy ra từ điểm hợp lệ trước vượt mức này (km/h).
const _maxSpeedKmh = 120.0;

/// Khoảng trống giữa hai điểm hợp lệ dài hơn mức này, đồng thời vị trí dời xa hơn
/// [_gapJump], thì gắn GPS gián đoạn. Máy chỉ ghi điểm khi đi được 10 m nên đứng yên
/// lâu (chờ đèn, chờ khách) không có điểm mới mà không mất đoạn đường nào.
const _gap = Duration(minutes: 2);
const _gapJump = 200.0;

/// Kết quả đo một chặng: số mét (null khi không có điểm hợp lệ) và trạng thái GPS.
class TrackMeasure {
  const TrackMeasure(this.meters, this.state);
  final int? meters;
  final GpsState state;
}

/// Quãng đường giữa hai tọa độ theo công thức haversine (mét).
double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const earth = 6371000.0;
  double rad(double degree) => degree * pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = sin(dLat / 2) * sin(dLat / 2) + cos(rad(lat1)) * cos(rad(lat2)) * sin(dLng / 2) * sin(dLng / 2);
  return earth * 2 * atan2(sqrt(a), sqrt(1 - a));
}

/// Cộng quãng đường của một chặng từ các điểm đã ghi (research R2).
TrackMeasure measureTrack(List<RunPoint> points) {
  final ordered = [...points]..sort((a, b) => a.seq.compareTo(b.seq));
  RunPoint? last;
  var total = 0.0;
  var gap = false;
  for (final point in ordered) {
    if (point.accuracy > _maxAccuracy) continue;
    if (last != null) {
      final meters = distanceMeters(last.lat, last.lng, point.lat, point.lng);
      final seconds = point.recordedAt.difference(last.recordedAt).inMilliseconds / 1000;
      if (seconds <= 0) continue;
      final kmh = meters / seconds * 3.6;
      if (kmh > _maxSpeedKmh) continue;
      if (point.recordedAt.difference(last.recordedAt) > _gap && meters > _gapJump) gap = true;
      total += meters;
    }
    last = point;
  }
  if (last == null) return const TrackMeasure(null, GpsState.none);
  return TrackMeasure(total.round(), gap ? GpsState.gap : GpsState.ok);
}

/// "3,4 km"; không có số thì "Không có GPS".
String formatKm(int? meters) {
  if (meters == null) return 'Không có GPS';
  final tenths = (meters / 100).round();
  return '${tenths ~/ 10},${tenths % 10} km';
}

/// Đọc km nhân viên gõ ("2,5" hoặc "2.5") ra mét; ngoài 0–500 km thì null.
int? parseKm(String text) {
  final value = double.tryParse(text.trim().replaceAll(',', '.'));
  if (value == null || value < 0 || value > 500) return null;
  return (value * 1000).round();
}
