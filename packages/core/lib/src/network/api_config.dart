/// Địa chỉ backend, cấu hình lúc build bằng `--dart-define=API_BASE_URL=...`.
class ApiConfig {
  ApiConfig._();

  static const String defaultBaseUrl = 'http://localhost:3000';
  static const String _configured = String.fromEnvironment('API_BASE_URL');

  /// Trả về địa chỉ đã chuẩn hóa, không có dấu `/` ở cuối.
  static String resolve([String configured = _configured]) {
    final value = configured.trim();
    final url = value.isEmpty ? defaultBaseUrl : value;
    return url.replaceFirst(RegExp(r'/+$'), '');
  }
}
