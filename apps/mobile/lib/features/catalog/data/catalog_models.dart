/// Mẫu bày trí cho nhân viên: tên, các bước, id ảnh (`GET /me/templates/:id`, specs/013 US2).
class TemplateInfo {
  const TemplateInfo({
    required this.id,
    required this.name,
    required this.steps,
    required this.photoIds,
    required this.isActive,
  });

  factory TemplateInfo.fromJson(Map<String, dynamic> json) => TemplateInfo(
    id: json['id'] as String,
    name: json['name'] as String,
    steps: ((json['steps'] as List<dynamic>?) ?? const []).cast<String>(),
    photoIds: ((json['photoIds'] as List<dynamic>?) ?? const []).cast<String>(),
    isActive: json['isActive'] as bool? ?? true,
  );

  final String id;
  final String name;
  final List<String> steps;
  final List<String> photoIds;

  /// Mẫu đã ngưng vẫn mở được từ đơn cũ.
  final bool isActive;

  bool get isEmpty => steps.isEmpty && photoIds.isEmpty;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'steps': steps, 'photoIds': photoIds, 'isActive': isActive};
}

/// Dữ liệu tra cứu kèm giờ của bản lưu khi đang mất mạng (null là vừa tải từ máy chủ).
class Fetched<T> {
  const Fetched(this.data, {this.offlineAt});

  final T data;
  final DateTime? offlineAt;
}

/// Một món hàng chuẩn của gói.
class PackageItemInfo {
  const PackageItemInfo({required this.name, required this.unit, required this.quantity, this.note = ''});

  factory PackageItemInfo.fromJson(Map<String, dynamic> json) => PackageItemInfo(
    name: json['name'] as String? ?? '',
    unit: json['unit'] as String? ?? '',
    quantity: (json['quantity'] as num? ?? 0).toInt(),
    note: json['note'] as String? ?? '',
  );

  final String name, unit, note;
  final int quantity;
}

/// Gói đang bán kèm hàng chuẩn (specs/013 US4).
class PackageInfo {
  const PackageInfo({required this.id, required this.name, required this.priceVnd, required this.items});

  factory PackageInfo.fromJson(Map<String, dynamic> json) => PackageInfo(
    id: json['id'] as String,
    name: json['name'] as String,
    priceVnd: (json['priceVnd'] as num).toInt(),
    items: [
      for (final item in (json['items'] as List?) ?? const [])
        PackageItemInfo.fromJson(Map<String, dynamic>.from(item as Map)),
    ],
  );

  final String id;
  final String name;
  final int priceVnd;
  final List<PackageItemInfo> items;
}

/// Mẫu đang dùng trong danh sách tra cứu.
class TemplateSummary {
  const TemplateSummary({required this.id, required this.name, required this.steps, required this.photoIds});

  factory TemplateSummary.fromJson(Map<String, dynamic> json) => TemplateSummary(
    id: json['id'] as String,
    name: json['name'] as String,
    steps: ((json['steps'] as List?) ?? const []).cast<String>(),
    photoIds: ((json['photoIds'] as List?) ?? const []).cast<String>(),
  );

  final String id;
  final String name;
  final List<String> steps;
  final List<String> photoIds;
}

/// Thông tin công ty (specs/013 US5); chuỗi rỗng là chưa có.
class CompanyInfo {
  const CompanyInfo({required this.name, required this.address, required this.phone});

  factory CompanyInfo.fromJson(Map<String, dynamic> json) => CompanyInfo(
    name: json['name'] as String? ?? '',
    address: json['address'] as String? ?? '',
    phone: json['phone'] as String? ?? '',
  );

  final String name, address, phone;
}

/// Toàn bộ tra cứu của nhân viên (`GET /me/catalog`).
class CatalogInfo {
  const CatalogInfo({required this.packages, required this.templates, required this.company});

  factory CatalogInfo.fromJson(Map<String, dynamic> json) => CatalogInfo(
    packages: [
      for (final item in (json['packages'] as List?) ?? const [])
        PackageInfo.fromJson(Map<String, dynamic>.from(item as Map)),
    ],
    templates: [
      for (final item in (json['templates'] as List?) ?? const [])
        TemplateSummary.fromJson(Map<String, dynamic>.from(item as Map)),
    ],
    company: CompanyInfo.fromJson(Map<String, dynamic>.from((json['company'] as Map?) ?? const {})),
  );

  final List<PackageInfo> packages;
  final List<TemplateSummary> templates;
  final CompanyInfo company;
}
