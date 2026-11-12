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
      priceVnd = (json['priceVnd'] as num? ?? 0).toInt(),
      depositVnd = (json['depositVnd'] as num? ?? 0).toInt(),
      dueVnd = (json['dueVnd'] as num? ?? 0).toInt(),
      gifts = json['gifts'],
      note = json['note'] as String? ?? '',
      failedContactCount = (json['failedContactCount'] as num? ?? 0).toInt(),
      contacts = (json['contacts'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)).toList(),
      run = json['run'] == null ? null : CourierRun.fromJson(Map<String, dynamic>.from(json['run'] as Map)),
      wageVnd = (json['wage'] as Map?)?['totalVnd'] == null ? null : ((json['wage'] as Map)['totalVnd'] as num).toInt(),
      completion = json['completion'] == null
          ? null
          : OrderCompletionInfo.fromJson(Map<String, dynamic>.from(json['completion'] as Map));

  final Map<String, dynamic> raw;
  final String id, code, status, customerName, district, address, ceremonyTime, packageName, templateName, note;
  final DateTime ceremonyDate;
  final List<String> phones;
  final List<Map<String, dynamic>> items, contacts;
  final int depositVnd, failedContactCount;

  /// Giá đơn và còn phải thu (giá − cọc) do máy chủ tính; app chỉ hiển thị và điền sẵn (Phase 6).
  final int priceVnd, dueVnd;
  final dynamic gifts;

  /// Lượt chạy chưa hủy gần nhất trên máy chủ (Phase 5).
  final CourierRun? run;

  /// Công giao máy chủ tính cho đơn hoàn thành (Phase 6).
  final int? wageVnd;

  /// Bản hoàn thành máy chủ đã nhận (Phase 6).
  final OrderCompletionInfo? completion;
}

/// Bản hoàn thành của đơn như máy chủ trả về.
class OrderCompletionInfo {
  OrderCompletionInfo.fromJson(Map<String, dynamic> json)
    : completedAt = DateTime.parse(json['completedAt'] as String),
      method = json['method'] as String,
      cashVnd = (json['cashVnd'] as num? ?? 0).toInt(),
      transferVnd = (json['transferVnd'] as num? ?? 0).toInt(),
      note = json['note'] as String? ?? '';

  final DateTime completedAt;
  final String method, note;
  final int cashVnd, transferVnd;
}
