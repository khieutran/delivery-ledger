import 'package:so_giao_hang_admin/features/catalog/data/catalog_repository.dart';

/// Danh mục giả giống dữ liệu mẫu của seed.
class FakeCatalogRepository implements CatalogRepository {
  List<CatalogPackage> packages = const [
    CatalogPackage(id: 'p1', name: 'Gói 1', priceVnd: 999000, isActive: true),
    CatalogPackage(id: 'p2', name: 'Gói 2', priceVnd: 1990000, isActive: true),
    CatalogPackage(id: 'p3', name: 'Gói Mụ cao cấp', priceVnd: 2450000, isActive: true),
    CatalogPackage(id: 'p4', name: 'Gói Đầy tháng cao cấp', priceVnd: 3290000, isActive: true),
    CatalogPackage(id: 'p5', name: 'Gói Thần tài', priceVnd: 1490000, isActive: true),
    CatalogPackage(id: 'p6', name: 'Gói Nhà mới', priceVnd: 2890000, isActive: true),
    CatalogPackage(id: 'p7', name: 'Gói Xe', priceVnd: 790000, isActive: true),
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
      CatalogTemplate(
        id: 't$index',
        name: name,
        isActive: true,
        items: const [CatalogItem(name: 'Trái cây', unit: 'mâm', quantity: 1)],
      ),
  ];

  @override
  Future<List<CatalogPackage>> packagesList() async => packages;

  @override
  Future<List<CatalogTemplate>> templatesList() async => templates;

  @override
  Future<void> createPackage(String name, int priceVnd) async {}

  @override
  Future<void> updatePackage(String id, {String? name, int? priceVnd, bool? isActive}) async {}

  @override
  Future<void> createTemplate(String name, List<CatalogItem> items) async {}

  @override
  Future<void> updateTemplate(String id, {String? name, bool? isActive, List<CatalogItem>? items}) async {}
}
