/// Trạng thái GPS của một chặng.
enum GpsState {
  ok('OK'),
  gap('GAP'),
  none('NONE');

  const GpsState(this.wire);

  /// Giá trị gửi lên máy chủ.
  final String wire;

  static GpsState fromWire(String? value) =>
      GpsState.values.firstWhere((state) => state.wire == value, orElse: () => GpsState.ok);
}

/// Một điểm vị trí ghi trong lúc chạy đơn.
class RunPoint {
  const RunPoint({required this.seq, required this.lat, required this.lng, required this.accuracy, required this.recordedAt});

  RunPoint.fromJson(Map<String, dynamic> json)
    : seq = (json['seq'] as num).toInt(),
      lat = (json['lat'] as num).toDouble(),
      lng = (json['lng'] as num).toDouble(),
      accuracy = (json['accuracy'] as num).toDouble(),
      recordedAt = DateTime.parse(json['recordedAt'] as String);

  final int seq;
  final double lat, lng, accuracy;
  final DateTime recordedAt;

  Map<String, dynamic> toJson() => {
    'seq': seq,
    'lat': lat,
    'lng': lng,
    'accuracy': accuracy,
    'recordedAt': recordedAt.toUtc().toIso8601String(),
  };
}

/// Lượt chạy như máy chủ trả về trong đơn (`run`).
class CourierRun {
  CourierRun.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      startedAt = DateTime.parse(json['startedAt'] as String),
      arrivedAt = json['arrivedAt'] == null ? null : DateTime.parse(json['arrivedAt'] as String),
      gpsMeters = (json['gpsMeters'] as num?)?.toInt(),
      editedMeters = (json['editedMeters'] as num?)?.toInt(),
      gpsState = GpsState.fromWire(json['gpsState'] as String?),
      hasPhoto = json['hasPhoto'] as bool? ?? false;

  final String id;
  final DateTime startedAt;
  final DateTime? arrivedAt;
  final int? gpsMeters, editedMeters;
  final GpsState gpsState;
  final bool hasPhoto;

  /// Km dùng về sau: số đã sửa nếu có, không thì số GPS.
  int? get meters => editedMeters ?? gpsMeters;
}
