import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class StaffRouteStop {
  StaffRouteStop.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      code = json['code'] as String? ?? '',
      customerName = json['customerName'] as String? ?? '',
      district = json['district'] as String? ?? '',
      address = json['address'] as String? ?? '',
      time = json['ceremonyTime'] as String?;

  final String id, code, customerName, district, address;
  final String? time;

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

  Future<StaffRoute> get(String courierId, DateTime day) async {
    final query = 'courierId=${Uri.encodeQueryComponent(courierId)}&day=${_day(day)}';
    final result = await _api.request('GET', '/routes?$query', token: _token());
    return StaffRoute.fromJson(Map<String, dynamic>.from(result as Map));
  }

  String _day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
