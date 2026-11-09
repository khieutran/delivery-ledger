import 'run.dart';

class CourierOrder {
  CourierOrder.fromJson(Map<String, dynamic> json)
    : raw = Map<String, dynamic>.from(json),
      id = json['id'] as String,
      code = json['code'] as String? ?? '',
      status = json['status'] as String? ?? 'ASSIGNED',
      customerName = json['customerName'] as String? ?? '',
      phones = List<String>.from(json['phones'] as List? ?? []),
      district = json['district'] as String? ?? '',
      address = json['address'] as String? ?? '',
      ceremonyDate = DateTime.parse(json['ceremonyDate'] as String),
      ceremonyTime = json['ceremonyTime'] as String? ?? '',
      packageName = json['packageName'] as String? ?? '',
      templateName = json['templateName'] as String? ?? '',
      items = (json['items'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)).toList(),
      depositVnd = (json['depositVnd'] as num? ?? 0).toInt(),
      gifts = json['gifts'],
      note = json['note'] as String? ?? '',
      failedContactCount = (json['failedContactCount'] as num? ?? 0).toInt(),
      contacts = (json['contacts'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)).toList(),
      run = json['run'] == null ? null : CourierRun.fromJson(Map<String, dynamic>.from(json['run'] as Map));

  final Map<String, dynamic> raw;
  final String id, code, status, customerName, district, address, ceremonyTime, packageName, templateName, note;
  final DateTime ceremonyDate;
  final List<String> phones;
  final List<Map<String, dynamic>> items, contacts;
  final int depositVnd, failedContactCount;
  final dynamic gifts;

  /// Lượt chạy chưa hủy gần nhất trên máy chủ (Phase 5).
  final CourierRun? run;
}
