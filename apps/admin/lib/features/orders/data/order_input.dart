import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../catalog/data/catalog_repository.dart';
import 'orders_repository.dart';

/// Gói và mẫu đang dùng, để đổi tên trong đơn thành mã trong danh mục.
class CatalogSnapshot {
  const CatalogSnapshot({required this.packages, required this.templates});

  final List<CatalogPackage> packages;
  final List<CatalogTemplate> templates;

  List<CatalogPackage> get activePackages => packages.where((item) => item.isActive).toList();
  List<CatalogTemplate> get activeTemplates => templates.where((item) => item.isActive).toList();

  CatalogPackage? packageNamed(String? name) {
    if (name == null) return null;
    return packages.where((item) => item.name.toLowerCase() == name.trim().toLowerCase()).firstOrNull;
  }

  CatalogTemplate? templateNamed(String? name) {
    if (name == null) return null;
    return templates.where((item) => item.name.toLowerCase() == name.trim().toLowerCase()).firstOrNull;
  }

  Map<String, int> get packagePrices => {for (final item in activePackages) item.name: item.priceVnd};
  Set<String> get templateNames => activeTemplates.map((item) => item.name).toSet();
}

/// Dữ liệu gửi máy chủ cho một đơn đọc từ file. Gói có trong danh mục thì kèm hàng chuẩn của gói (specs/013 FR-002).
Map<String, dynamic> draftToInput(OrderDraft draft, CatalogSnapshot catalog, {required String source}) {
  final package = catalog.packageNamed(draft.packageName);
  final template = catalog.templateNamed(draft.templateName);
  return {
    'customerName': draft.customerName.trim(),
    'phones': draft.phones,
    'district': draft.district,
    'address': draft.address.trim(),
    'ceremonyDate': OrdersRepository.day(draft.ceremonyDate!),
    'ceremonyTime': draft.ceremonyTime,
    'packageId': package?.id,
    'packageName': package?.name ?? draft.packageName ?? '',
    'priceVnd': draft.priceVnd,
    'templateId': template?.id,
    'templateName': template?.name ?? draft.templateName.trim(),
    'depositVnd': draft.depositVnd,
    'note': draft.note,
    'staffLabel': draft.staffLabel,
    'source': source,
    'items': [for (final item in package?.items ?? const <CatalogItem>[]) item.toJson()],
  };
}
