import 'package:flutter/foundation.dart';

import '../../data/catalog_models.dart';
import '../../data/catalog_repository.dart';

/// Danh mục tra cứu của nhân viên: gói, mẫu, công ty; mất mạng dùng bản lưu (specs/013 US4, US5).
class CatalogController extends ChangeNotifier {
  CatalogController(this.repository);

  final CatalogRepository repository;

  CatalogInfo? _info;
  DateTime? _offlineAt;
  Object? _error;
  bool _loading = false;

  CatalogInfo? get info => _info;

  /// Giờ của bản lưu khi đang mất mạng; null là vừa tải từ máy chủ.
  DateTime? get offlineAt => _offlineAt;

  /// Lỗi khi không có gì để hiện (mất mạng và chưa từng tải).
  Object? get error => _error;
  bool get loading => _loading;

  PackageInfo? package(String id) => _info?.packages.where((pkg) => pkg.id == id).firstOrNull;

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      final fetched = await repository.catalog();
      _info = fetched.data;
      _offlineAt = fetched.offlineAt;
      _error = null;
    } on Exception catch (error) {
      if (_info == null) _error = error;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
