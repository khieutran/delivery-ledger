import 'dart:typed_data';

import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class CatalogPackage {
  const CatalogPackage({
    required this.id,
    required this.name,
    required this.priceVnd,
    required this.isActive,
    this.items = const [],
  });

  factory CatalogPackage.fromJson(Map<String, dynamic> json) => CatalogPackage(
    id: json['id'] as String,
    name: json['name'] as String,
    priceVnd: json['priceVnd'] as int,
    isActive: json['isActive'] as bool,
    items: ((json['items'] as List<dynamic>?) ?? const [])
        .map((item) => CatalogItem.fromJson(item as Map<String, dynamic>))
        .toList(),
  );

  final String id;
  final String name;
  final int priceVnd;
  final bool isActive;

  /// Hàng chuẩn của gói: đơn mới điền sẵn từ đây (specs/013 FR-001, FR-002).
  final List<CatalogItem> items;
}

class CatalogItem {
  const CatalogItem({required this.name, required this.unit, required this.quantity, this.note = ''});

  factory CatalogItem.fromJson(Map<String, dynamic> json) => CatalogItem(
    name: json['name'] as String,
    unit: json['unit'] as String,
    quantity: json['quantity'] as int,
    note: json['note'] as String? ?? '',
  );

  final String name;
  final String unit;
  final int quantity;
  final String note;

  Map<String, dynamic> toJson() => {'name': name, 'unit': unit, 'quantity': quantity, 'note': note};
}

/// Mẫu bày trí: chỉ còn ảnh và cách bày, hàng hóa nằm ở gói (specs/013 R1).
class CatalogTemplate {
  const CatalogTemplate({
    required this.id,
    required this.name,
    required this.isActive,
    this.steps = const [],
    this.photos = const [],
  });

  factory CatalogTemplate.fromJson(Map<String, dynamic> json) => CatalogTemplate(
    id: json['id'] as String,
    name: json['name'] as String,
    isActive: json['isActive'] as bool,
    steps: ((json['steps'] as List<dynamic>?) ?? const []).cast<String>(),
    photos: ((json['photos'] as List<dynamic>?) ?? const [])
        .map((photo) => TemplatePhotoInfo.fromJson(photo as Map<String, dynamic>))
        .toList(),
  );

  final String id;
  final String name;
  final bool isActive;

  /// Các bước bày trí theo thứ tự.
  final List<String> steps;

  /// Ảnh mẫu theo thứ tự hiển thị, tối đa 6.
  final List<TemplatePhotoInfo> photos;
}

class TemplatePhotoInfo {
  const TemplatePhotoInfo({required this.id, required this.contentType, required this.sizeBytes});

  factory TemplatePhotoInfo.fromJson(Map<String, dynamic> json) => TemplatePhotoInfo(
    id: json['id'] as String,
    contentType: json['contentType'] as String,
    sizeBytes: json['sizeBytes'] as int,
  );

  final String id;
  final String contentType;
  final int sizeBytes;
}

/// Gói, giá và mẫu trên máy chủ.
class CatalogRepository {
  CatalogRepository({required ApiClient api, required String? Function() token}) : _api = api, _token = token;

  final ApiClient _api;
  final String? Function() _token;

  Future<dynamic> _call(String method, String path, [Object? body]) =>
      _api.request(method, path, token: _token(), body: body);

  Future<List<CatalogPackage>> packagesList() async {
    final result = await _call('GET', '/packages') as List<dynamic>;
    return result.map((item) => CatalogPackage.fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<List<CatalogTemplate>> templatesList() async {
    final result = await _call('GET', '/templates') as List<dynamic>;
    return result.map((item) => CatalogTemplate.fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<void> createPackage(String name, int priceVnd, {List<CatalogItem> items = const []}) => _call(
    'POST',
    '/packages',
    {'name': name, 'priceVnd': priceVnd, 'items': items.map((item) => item.toJson()).toList()},
  );

  Future<void> updatePackage(String id, {String? name, int? priceVnd, bool? isActive, List<CatalogItem>? items}) =>
      _call('PATCH', '/packages/$id', {
        'name': ?name,
        'priceVnd': ?priceVnd,
        'isActive': ?isActive,
        if (items != null) 'items': items.map((item) => item.toJson()).toList(),
      });

  Future<void> createTemplate(String name, {List<String> steps = const []}) =>
      _call('POST', '/templates', {'name': name, 'steps': steps});

  Future<void> updateTemplate(
    String id, {
    String? name,
    bool? isActive,
    List<String>? steps,
    List<String>? photoOrder,
  }) => _call('PATCH', '/templates/$id', {
    'name': ?name,
    'isActive': ?isActive,
    'steps': ?steps,
    'photoOrder': ?photoOrder,
  });

  HttpApiClient get _http {
    final api = _api;
    if (api is! HttpApiClient) throw const ConnectionException();
    return api;
  }

  /// Tải một ảnh JPEG hoặc PNG lên mẫu; thân là byte ảnh, không bọc JSON (contracts/api.md).
  Future<TemplatePhotoInfo> uploadPhoto(String templateId, Uint8List bytes, String contentType) async {
    final result = await _http.upload('/templates/$templateId/photos', bytes, contentType, token: _token());
    return TemplatePhotoInfo.fromJson(result as Map<String, dynamic>);
  }

  Future<void> deletePhoto(String templateId, String photoId) =>
      _call('DELETE', '/templates/$templateId/photos/$photoId');

  Future<Uint8List> photoBytes(String photoId) =>
      _http.bytes('/template-photos/${Uri.encodeComponent(photoId)}', token: _token());
}
