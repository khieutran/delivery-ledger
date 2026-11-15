import 'dart:convert';
import 'dart:typed_data';

import 'package:so_giao_hang_admin/features/catalog/data/catalog_repository.dart';

/// Danh mục giả giống dữ liệu mẫu của seed.
class FakeCatalogRepository implements CatalogRepository {
  List<CatalogPackage> packages = const [
    CatalogPackage(
      id: 'p1',
      name: 'Gói 1',
      priceVnd: 999000,
      isActive: true,
      items: [
        CatalogItem(name: 'Trái cây', unit: 'mâm', quantity: 1),
        CatalogItem(name: 'Hoa cúng', unit: 'bình', quantity: 1),
        CatalogItem(name: 'Nhang đèn', unit: 'bộ', quantity: 1),
      ],
    ),
    CatalogPackage(
      id: 'p2',
      name: 'Gói 2',
      priceVnd: 1990000,
      isActive: true,
      items: [CatalogItem(name: 'Gà luộc', unit: 'con', quantity: 1)],
    ),
    CatalogPackage(id: 'p3', name: 'Gói Mụ cao cấp', priceVnd: 2450000, isActive: true),
    CatalogPackage(id: 'p4', name: 'Gói Đầy tháng cao cấp', priceVnd: 3290000, isActive: true),
    CatalogPackage(id: 'p5', name: 'Gói Thần tài', priceVnd: 1490000, isActive: true),
    CatalogPackage(
      id: 'p6',
      name: 'Gói Nhà mới',
      priceVnd: 2890000,
      isActive: true,
      items: [
        CatalogItem(name: 'Gà luộc', unit: 'con', quantity: 1),
        CatalogItem(name: 'Xôi', unit: 'dĩa', quantity: 1),
      ],
    ),
    CatalogPackage(
      id: 'p7',
      name: 'Gói Xe',
      priceVnd: 790000,
      isActive: true,
      items: [CatalogItem(name: 'Trái cây', unit: 'mâm', quantity: 1)],
    ),
  ];
  List<CatalogTemplate> templates = [
    for (final (index, name) in [
      'Đầy tháng bé gái',
      'Đầy tháng bé trai',
      'Thôi nôi bé gái',
      'Thôi nôi bé trai',
      'Cúng mụ bé gái',
      'Cúng mụ bé trai',
      'Thần tài thổ địa',
      'Nhà mới',
      'Cúng xe mới',
    ].indexed)
      CatalogTemplate(id: 't$index', name: name, isActive: true),
  ];

  @override
  Future<List<CatalogPackage>> packagesList() async => packages;

  @override
  Future<List<CatalogTemplate>> templatesList() async => templates;

  @override
  Future<void> createPackage(String name, int priceVnd, {List<CatalogItem> items = const []}) async {}

  @override
  Future<void> updatePackage(
    String id, {
    String? name,
    int? priceVnd,
    bool? isActive,
    List<CatalogItem>? items,
  }) async {}

  /// Thao tác với mẫu và ảnh, để test kiểm.
  final calls = <String>[];
  int _nextPhoto = 0;

  @override
  Future<void> createTemplate(String name, {List<String> steps = const []}) async =>
      calls.add('createTemplate $name ${steps.join('|')}');

  @override
  Future<void> updateTemplate(
    String id, {
    String? name,
    bool? isActive,
    List<String>? steps,
    List<String>? photoOrder,
  }) async => calls.add(
    'updateTemplate $id'
    '${name == null ? '' : ' name=$name'}'
    '${steps == null ? '' : ' steps=${steps.join('|')}'}'
    '${photoOrder == null ? '' : ' order=${photoOrder.join(',')}'}',
  );

  @override
  Future<TemplatePhotoInfo> uploadPhoto(String templateId, Uint8List bytes, String contentType) async {
    calls.add('upload $templateId ${bytes.length} $contentType');
    return TemplatePhotoInfo(id: 'new${_nextPhoto++}', contentType: contentType, sizeBytes: bytes.length);
  }

  @override
  Future<void> deletePhoto(String templateId, String photoId) async => calls.add('deletePhoto $templateId $photoId');

  @override
  Future<Uint8List> photoBytes(String photoId) async => _png;
}

/// Ảnh PNG 1×1 thật để `Image.memory` vẽ được trong test.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);
