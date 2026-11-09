import 'package:geolocator/geolocator.dart';

/// Một lần đọc vị trí.
class LocationFix {
  const LocationFix({required this.lat, required this.lng, required this.accuracy, required this.time});
  final double lat, lng, accuracy;
  final DateTime time;
}

/// Ghi vị trí trong lúc chạy đơn. Bản thật chạy dịch vụ nền có thông báo thường trực;
/// test thay bằng luồng giả.
abstract class LocationTracker {
  /// Xin quyền vị trí khi dùng app (không xin quyền vị trí nền); trả false khi không được phép.
  Future<bool> ensureAccess();

  /// Bắt đầu nhận vị trí, kèm thông báo thường trực [title] và [text] trên máy.
  Stream<LocationFix> start({required String title, required String text});

  Future<void> stop();

  /// Một lần đọc vị trí (lúc chụp ảnh tới nơi); null khi không đọc được.
  Future<LocationFix?> current();
}

/// Bản thật dùng geolocator (research R1).
class GeolocatorTracker implements LocationTracker {
  @override
  Future<bool> ensureAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) return false;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
    return permission == LocationPermission.whileInUse || permission == LocationPermission.always;
  }

  @override
  Stream<LocationFix> start({required String title, required String text}) {
    final settings = AndroidSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10,
      intervalDuration: const Duration(seconds: 5),
      foregroundNotificationConfig: ForegroundNotificationConfig(
        notificationTitle: title,
        notificationText: text,
        notificationIcon: const AndroidResource(name: 'ic_notification', defType: 'drawable'),
        enableWakeLock: true,
        setOngoing: true,
      ),
    );
    return Geolocator.getPositionStream(locationSettings: settings).map(_fix);
  }

  // Luồng dừng khi người nghe hủy đăng ký; RunController giữ và hủy đăng ký.
  @override
  Future<void> stop() async {}

  @override
  Future<LocationFix?> current() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 10)),
      );
      return _fix(position);
    } catch (_) {
      return null;
    }
  }

  LocationFix _fix(Position position) => LocationFix(
    lat: position.latitude,
    lng: position.longitude,
    accuracy: position.accuracy,
    time: position.timestamp.toUtc(),
  );
}
