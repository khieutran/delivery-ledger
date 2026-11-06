import 'dart:convert';

import 'package:http/http.dart' as http;

enum HealthState { connected, unhealthy, disconnected }

/// Kết quả kiểm tra backend. [version] có khi backend trả lời hợp lệ.
class HealthResult {
  const HealthResult(this.state, {this.version});

  final HealthState state;
  final String? version;
}

typedef HealthCheck = Future<HealthResult> Function();

/// Gọi `GET /health`. Không ném lỗi: mọi sự cố đều trở thành một [HealthResult].
class HealthClient {
  HealthClient({
    required this.baseUrl,
    http.Client? client,
    this.timeout = defaultTimeout,
  }) : _client = client ?? http.Client();

  static const Duration defaultTimeout = Duration(seconds: 5);

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  Future<HealthResult> check() async {
    try {
      final response = await _client.get(Uri.parse('$baseUrl/health')).timeout(timeout);
      final version = _readVersion(response.body);
      if (version == null) return const HealthResult(HealthState.disconnected);

      return switch (response.statusCode) {
        200 => HealthResult(HealthState.connected, version: version),
        503 => HealthResult(HealthState.unhealthy, version: version),
        _ => const HealthResult(HealthState.disconnected),
      };
    } on Exception {
      return const HealthResult(HealthState.disconnected);
    }
  }

  String? _readVersion(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) return null;
    final version = decoded['version'];
    return version is String ? version : null;
  }
}
