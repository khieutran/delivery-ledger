import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class CatalogPackage {
  const CatalogPackage({required this.id, required this.name, required this.priceVnd, required this.isActive});

  factory CatalogPackage.fromJson(Map<String, dynamic> json) => CatalogPackage(
    id: json['id'] as String,
    name: json['name'] as String,
    priceVnd: json['priceVnd'] as int,
    isActive: json['isActive'] as bool,
  );

  final String id;
  final String name;
  final int priceVnd;
  final bool isActive;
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

class CatalogTemplate {
  const CatalogTemplate({required this.id, required this.name, required this.isActive, required this.items});

  factory CatalogTemplate.fromJson(Map<String, dynamic> json) => CatalogTemplate(
    id: json['id'] as String,
    name: json['name'] as String,
    isActive: json['isActive'] as bool,
    items: (json['items'] as List<dynamic>).map((item) => CatalogItem.fromJson(item as Map<String, dynamic>)).toList(),
  );

  final String id;
  final String name;
  final bool isActive;
  final List<CatalogItem> items;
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

  Future<void> createPackage(String name, int priceVnd) =>
      _call('POST', '/packages', {'name': name, 'priceVnd': priceVnd});

  Future<void> updatePackage(String id, {String? name, int? priceVnd, bool? isActive}) =>
      _call('PATCH', '/packages/$id', {'name': ?name, 'priceVnd': ?priceVnd, 'isActive': ?isActive});

  Future<void> createTemplate(String name, List<CatalogItem> items) =>
      _call('POST', '/templates', {'name': name, 'items': items.map((item) => item.toJson()).toList()});

  Future<void> updateTemplate(String id, {String? name, bool? isActive, List<CatalogItem>? items}) => _call(
    'PATCH',
    '/templates/$id',
    {'name': ?name, 'isActive': ?isActive, if (items != null) 'items': items.map((item) => item.toJson()).toList()},
  );
}
