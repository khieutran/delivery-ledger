import 'dart:typed_data';

import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'catalog_cache.dart';
import 'catalog_models.dart';

/// Tra cứu gói, mẫu của nhân viên (chỉ đọc). Có mạng thì tải và lưu lại; mất mạng thì dùng bản lưu.
class CatalogRepository {
  CatalogRepository({required this.api, required this.token, required this.cache});

  final ApiClient api;
  final String? Function() token;
  final CatalogCache cache;

  /// Gói đang bán, mẫu đang dùng, thông tin công ty (specs/013 US4, US5).
  Future<Fetched<CatalogInfo>> catalog() async {
    try {
      final json = Map<String, dynamic>.from(await api.request('GET', '/me/catalog', token: token()) as Map);
      await cache.putCatalog(json);
      return Fetched(CatalogInfo.fromJson(json));
    } on ConnectionException {
      final saved = cache.catalog();
      if (saved == null) rethrow;
      return Fetched(CatalogInfo.fromJson(saved.json), offlineAt: saved.fetchedAt);
    }
  }

  /// Mẫu bày trí, kể cả mẫu đã ngưng. Mất mạng mà chưa có bản lưu thì ném [ConnectionException].
  Future<Fetched<TemplateInfo>> template(String id) async {
    try {
      final json = Map<String, dynamic>.from(
        await api.request('GET', '/me/templates/${Uri.encodeComponent(id)}', token: token()) as Map,
      );
      await cache.putTemplate(json);
      return Fetched(TemplateInfo.fromJson(json));
    } on ConnectionException {
      final saved = cache.template(id);
      if (saved == null) rethrow;
      return Fetched(TemplateInfo.fromJson(saved.json), offlineAt: saved.fetchedAt);
    }
  }

  /// Ảnh mẫu: lấy từ bản lưu nếu có, không thì tải rồi lưu. Không tải được thì null ("Ảnh chưa tải").
  Future<Uint8List?> photo(String id) async {
    final saved = cache.photo(id);
    if (saved != null) return saved;
    final client = api;
    if (client is! HttpApiClient) return null;
    try {
      final bytes = await client.bytes('/template-photos/${Uri.encodeComponent(id)}', token: token());
      await cache.putPhoto(id, bytes);
      return bytes;
    } on Exception {
      return null;
    }
  }
}
