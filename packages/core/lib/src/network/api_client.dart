import 'dart:typed_data';
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Backend từ chối yêu cầu, kèm mã và thông báo tiếng Việt.
class ApiException implements Exception {
  const ApiException(this.code, this.message, this.statusCode, {this.field});

  final String code;
  final String message;
  final int statusCode;

  /// Ô nhập bị lỗi khi máy chủ chỉ rõ (ví dụ `phone`), để hiện lỗi ngay dưới ô đó.
  final String? field;

  @override
  String toString() => 'ApiException($code)';
}

/// Không gọi được backend: mất mạng hoặc quá thời gian chờ.
class ConnectionException implements Exception {
  const ConnectionException();
}

abstract class ApiClient {
  /// Gọi khi một yêu cầu có mã phiên bị backend trả 401.
  void Function()? onUnauthorized;

  Future<dynamic> request(String method, String path, {String? token, Object? body});
}

class HttpApiClient implements ApiClient {
  HttpApiClient({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
    this.onUnauthorized,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  @override
  void Function()? onUnauthorized;

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    final http.Response response;
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      if (token != null) request.headers['authorization'] = 'Bearer $token';
      if (body != null) {
        request.headers['content-type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      response = await http.Response.fromStream(await _client.send(request).timeout(timeout));
    } on Exception {
      throw const ConnectionException();
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    }

    if (response.statusCode == 401 && token != null) onUnauthorized?.call();
    throw _toApiException(response);
  }

  /// Tải dữ liệu nhị phân (ví dụ ảnh tới nơi) kèm token; lỗi trả về như [request].
  Future<Uint8List> bytes(String path, {String? token}) async {
    final http.Response response;
    try {
      final request = http.Request('GET', Uri.parse('$baseUrl$path'));
      if (token != null) request.headers['authorization'] = 'Bearer $token';
      response = await http.Response.fromStream(await _client.send(request).timeout(timeout));
    } on Exception {
      throw const ConnectionException();
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return response.bodyBytes;
    if (response.statusCode == 401 && token != null) onUnauthorized?.call();
    throw _toApiException(response);
  }

  /// Tải lên dữ liệu nhị phân (ví dụ ảnh mẫu bày trí) bằng POST, thân là [bytes] với [contentType];
  /// trả JSON của máy chủ, lỗi trả về như [request].
  Future<dynamic> upload(String path, Uint8List bytes, String contentType, {String? token}) async {
    final http.Response response;
    try {
      final request = http.Request('POST', Uri.parse('$baseUrl$path'));
      if (token != null) request.headers['authorization'] = 'Bearer $token';
      request.headers['content-type'] = contentType;
      request.bodyBytes = bytes;
      response = await http.Response.fromStream(await _client.send(request).timeout(timeout));
    } on Exception {
      throw const ConnectionException();
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    }
    if (response.statusCode == 401 && token != null) onUnauthorized?.call();
    throw _toApiException(response);
  }

  ApiException _toApiException(http.Response response) {
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map<String, dynamic> && decoded['code'] is String && decoded['message'] is String) {
        return ApiException(
          decoded['code'] as String,
          decoded['message'] as String,
          response.statusCode,
          field: decoded['field'] is String ? decoded['field'] as String : null,
        );
      }
    } on FormatException {
      // Phản hồi không phải JSON, dùng thông báo chung bên dưới.
    }
    return ApiException('UNKNOWN', 'Có lỗi xảy ra, vui lòng thử lại', response.statusCode);
  }
}
