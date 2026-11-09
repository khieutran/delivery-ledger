import 'package:hive/hive.dart';

import 'run.dart';

enum LocalRunState { running, arrived, cancelled }

/// Lượt chạy như máy đang biết, kể cả khi chưa gửi được lên máy chủ.
class LocalRun {
  LocalRun({
    required this.runId,
    required this.orderId,
    required this.orderCode,
    required this.startedAt,
    this.state = LocalRunState.running,
    this.points = const [],
    this.sentSeq = -1,
    this.gpsDenied = false,
    this.arrivedAt,
    this.gpsMeters,
    this.editedMeters,
    this.gpsState = GpsState.ok,
    this.photoBase64,
  });

  LocalRun.fromJson(Map<String, dynamic> json)
    : runId = json['runId'] as String,
      orderId = json['orderId'] as String,
      orderCode = json['orderCode'] as String,
      startedAt = DateTime.parse(json['startedAt'] as String),
      state = LocalRunState.values.byName(json['state'] as String),
      points = (json['points'] as List? ?? [])
          .map((item) => RunPoint.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList(),
      sentSeq = (json['sentSeq'] as num? ?? -1).toInt(),
      gpsDenied = json['gpsDenied'] as bool? ?? false,
      arrivedAt = json['arrivedAt'] == null ? null : DateTime.parse(json['arrivedAt'] as String),
      gpsMeters = (json['gpsMeters'] as num?)?.toInt(),
      editedMeters = (json['editedMeters'] as num?)?.toInt(),
      gpsState = GpsState.fromWire(json['gpsState'] as String?),
      photoBase64 = json['photoBase64'] as String?;

  final String runId, orderId, orderCode;
  final DateTime startedAt;
  LocalRunState state;
  List<RunPoint> points;

  /// Số thứ tự điểm cuối đã đưa vào hàng chờ gửi.
  int sentSeq;

  /// Nhân viên không cho quyền vị trí: không ghi điểm, phải tự nhập km.
  bool gpsDenied;
  DateTime? arrivedAt;
  int? gpsMeters, editedMeters;
  GpsState gpsState;

  /// Ảnh tới nơi giữ trên máy để xem lại khi chưa đồng bộ.
  String? photoBase64;

  int? get meters => editedMeters ?? gpsMeters;

  Map<String, dynamic> toJson() => {
    'runId': runId,
    'orderId': orderId,
    'orderCode': orderCode,
    'startedAt': startedAt.toUtc().toIso8601String(),
    'state': state.name,
    'points': points.map((point) => point.toJson()).toList(),
    'sentSeq': sentSeq,
    'gpsDenied': gpsDenied,
    'arrivedAt': arrivedAt?.toUtc().toIso8601String(),
    'gpsMeters': gpsMeters,
    'editedMeters': editedMeters,
    'gpsState': gpsState.wire,
    'photoBase64': photoBase64,
  };
}

/// Lượt đang mở và các lượt đã tới hoặc đã hủy trên máy, giữ trong Hive qua mất mạng và tắt app.
class RunRepository {
  RunRepository(this.box);

  final Box<dynamic> box;

  LocalRun? get active {
    final raw = box.get('active');
    return raw == null ? null : LocalRun.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<void> saveActive(LocalRun? run) => run == null ? box.delete('active') : box.put('active', run.toJson());

  Map<String, LocalRun> get finished {
    final raw = Map<String, dynamic>.from(box.get('finished') as Map? ?? {});
    return raw.map((key, value) => MapEntry(key, LocalRun.fromJson(Map<String, dynamic>.from(value as Map))));
  }

  Future<void> saveFinished(LocalRun run) =>
      box.put('finished', {...finished.map((key, value) => MapEntry(key, value.toJson())), run.orderId: run.toJson()});

  Future<void> removeFinished(Iterable<String> orderIds) {
    final keep = {...finished}..removeWhere((key, _) => orderIds.contains(key));
    return box.put('finished', keep.map((key, value) => MapEntry(key, value.toJson())));
  }

  /// Đã giải thích lý do ghi vị trí cho nhân viên trên máy này chưa.
  bool get consentShown => box.get('consentShown') as bool? ?? false;

  Future<void> markConsentShown() => box.put('consentShown', true);

  Future<void> clear() async {
    await box.delete('active');
    await box.delete('finished');
  }
}
