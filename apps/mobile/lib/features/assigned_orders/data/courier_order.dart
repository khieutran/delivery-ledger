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
      packageId = json['packageId'] as String?,
      templateId = json['templateId'] as String?,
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
          : OrderCompletionInfo.fromJson(Map<String, dynamic>.from(json['completion'] as Map)),
      itemDiff = CourierItemDiff.maybe(json['itemDiff']);

  final Map<String, dynamic> raw;
  final String id, code, status, customerName, district, address, ceremonyTime, packageName, templateName, note;

  /// Gói và mẫu của đơn để mở nhanh từ chi tiết đơn (specs/013); null khi đơn không gắn hoặc bản lưu cũ.
  final String? packageId, templateId;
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

  /// So sánh hàng hóa với hàng chuẩn của gói (specs/013); `null` khi đơn cũ hoặc không có gói.
  final CourierItemDiff? itemDiff;
}

/// Một món hàng chuẩn hoặc món bớt.
class StandardItem {
  StandardItem.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String? ?? '',
      unit = json['unit'] as String? ?? '',
      quantity = (json['quantity'] as num? ?? 0).toInt(),
      note = json['note'] as String? ?? '';

  final String name, unit, note;
  final int quantity;
}

/// So sánh máy chủ tính sẵn (contracts/api.md `itemDiff`); app chỉ hiển thị.
class CourierItemDiff {
  CourierItemDiff._(Map<String, dynamic> json)
    : standardPackageName = json['standardPackageName'] as String? ?? '',
      standardPriceVnd = (json['standardPriceVnd'] as num? ?? 0).toInt(),
      standardItems = _items(json['standardItems']),
      removedItems = _items(json['removedItems']),
      added = (json['added'] as num? ?? 0).toInt(),
      removed = (json['removed'] as num? ?? 0).toInt(),
      changed = (json['changed'] as num? ?? 0).toInt(),
      matchesStandard = json['matchesStandard'] as bool? ?? false;

  static CourierItemDiff? maybe(Object? json) =>
      json is Map ? CourierItemDiff._(Map<String, dynamic>.from(json)) : null;

  static List<StandardItem> _items(Object? list) =>
      (list as List? ?? []).map((item) => StandardItem.fromJson(Map<String, dynamic>.from(item as Map))).toList();

  final String standardPackageName;
  final int standardPriceVnd;
  final List<StandardItem> standardItems, removedItems;
  final int added, removed, changed;
  final bool matchesStandard;

  /// "Gói 1 · thêm 1, bớt 1, đổi 1" hoặc "Đúng chuẩn Gói 1 · 3 món" (contracts/ui.md).
  String get summary {
    if (matchesStandard) return 'Đúng chuẩn $standardPackageName · ${standardItems.length} món';
    final parts = [if (added > 0) 'thêm $added', if (removed > 0) 'bớt $removed', if (changed > 0) 'đổi $changed'];
    return '$standardPackageName · ${parts.join(', ')}';
  }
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
