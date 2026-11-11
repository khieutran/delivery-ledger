import 'dart:typed_data';

import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Lượt chạy của một điểm dừng (Phase 5).
class StaffRun {
  StaffRun.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      startedAt = DateTime.parse(json['startedAt'] as String),
      arrivedAt = json['arrivedAt'] == null ? null : DateTime.parse(json['arrivedAt'] as String),
      gpsMeters = (json['gpsMeters'] as num?)?.toInt(),
      editedMeters = (json['editedMeters'] as num?)?.toInt(),
      editReason = json['editReason'] as String? ?? '',
      hasPhoto = json['hasPhoto'] as bool? ?? false,
      photoTakenAt = json['photoTakenAt'] == null ? null : DateTime.parse(json['photoTakenAt'] as String),
      photoLat = (json['photoLat'] as num?)?.toDouble(),
      photoLng = (json['photoLng'] as num?)?.toDouble();

  final String id;
  final DateTime startedAt;
  final DateTime? arrivedAt;
  final int? gpsMeters, editedMeters;
  final String editReason;
  final bool hasPhoto;
  final DateTime? photoTakenAt;
  final double? photoLat, photoLng;
}

class StaffRouteStop {
  StaffRouteStop.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      code = json['code'] as String? ?? '',
      customerName = json['customerName'] as String? ?? '',
      district = json['district'] as String? ?? '',
      address = json['address'] as String? ?? '',
      time = json['ceremonyTime'] as String?,
      status = json['status'] as String? ?? 'CONTACTED',
      run = json['run'] == null ? null : StaffRun.fromJson(Map<String, dynamic>.from(json['run'] as Map)),
      late = json['late'] as String?,
      arrivedLateMinutes = (json['arrivedLateMinutes'] as num?)?.toInt();

  final String id, code, customerName, district, address, status;
  final String? time;
  final StaffRun? run;

  /// `SOON`, `LATE` hoặc null; máy chủ tính.
  final String? late;
  final int? arrivedLateMinutes;

  /// Địa chỉ đầy đủ, cùng cách ghép với app nhân viên để so Cùng địa chỉ.
  String get place => [address, district].where((part) => part.trim().isNotEmpty).join(', ');
}

/// Tuyến trong ngày của một nhân viên, quản lý chỉ xem.
class StaffRoute {
  StaffRoute.fromJson(Map<String, dynamic> json)
    : companyName = (json['company'] as Map?)?['name'] as String? ?? '',
      companyAddress = (json['company'] as Map?)?['address'] as String? ?? '',
      nearMinutes = (json['nearMinutes'] as num? ?? 60).toInt(),
      status = json['status'] as String? ?? 'UNCONFIRMED',
      confirmedAt = json['confirmedAt'] == null ? null : DateTime.parse(json['confirmedAt'] as String),
      reasons = List<String>.from(json['reasons'] as List? ?? []),
      stops = (json['stops'] as List? ?? [])
          .map((item) => StaffRouteStop.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();

  final String companyName, companyAddress, status;
  final int nearMinutes;
  final DateTime? confirmedAt;
  final List<String> reasons;
  final List<StaffRouteStop> stops;

  List<RouteLeg> get legs => routeLegs([
    for (final stop in stops) RouteStop(id: stop.id, code: stop.code, address: stop.place, time: stop.time),
  ], nearMinutes: nearMinutes);
}

class StaffRouteRepository {
  StaffRouteRepository({required ApiClient api, required String? Function() token}) : _api = api, _token = token;

  final ApiClient _api;
  final String? Function() _token;

  /// Ảnh tới nơi của một lượt chạy.
  Future<Uint8List> photo(String runId) {
    final api = _api;
    if (api is! HttpApiClient) throw const ConnectionException();
    return api.bytes('/runs/${Uri.encodeComponent(runId)}/photo', token: _token());
  }

  /// Quản lý sửa km kèm lý do.
  Future<void> editKm(String runId, int editedMeters, String reason) => _api.request(
    'PATCH',
    '/runs/${Uri.encodeComponent(runId)}/km',
    token: _token(),
    body: {'editedMeters': editedMeters, 'reason': reason},
  );

  Future<StaffRoute> get(String courierId, DateTime day) async {
    final query = 'courierId=${Uri.encodeQueryComponent(courierId)}&day=${_day(day)}';
    final result = await _api.request('GET', '/routes?$query', token: _token());
    return StaffRoute.fromJson(Map<String, dynamic>.from(result as Map));
  }

  String _day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
