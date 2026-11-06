import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

HealthClient clientWith(MockClientHandler handler, {Duration? timeout}) {
  return HealthClient(
    baseUrl: 'http://backend.test',
    client: MockClient(handler),
    timeout: timeout ?? HealthClient.defaultTimeout,
  );
}

void main() {
  test('thời gian chờ mặc định là 5 giây', () {
    expect(HealthClient.defaultTimeout, const Duration(seconds: 5));
  });

  test('gọi đúng địa chỉ /health', () async {
    late Uri called;
    await clientWith((request) async {
      called = request.url;
      return http.Response('{"status":"ok","version":"0.1.0","database":"up"}', 200);
    }).check();
    expect(called.toString(), 'http://backend.test/health');
  });

  test('200 trả đã kết nối kèm phiên bản', () async {
    final result = await clientWith(
      (_) async => http.Response('{"status":"ok","version":"0.1.0","database":"up"}', 200),
    ).check();
    expect(result.state, HealthState.connected);
    expect(result.version, '0.1.0');
  });

  test('503 trả backend không khỏe kèm phiên bản', () async {
    final result = await clientWith(
      (_) async => http.Response('{"status":"error","version":"0.1.0","database":"down"}', 503),
    ).check();
    expect(result.state, HealthState.unhealthy);
    expect(result.version, '0.1.0');
  });

  test('lỗi mạng trả mất kết nối', () async {
    final result = await clientWith((_) async => throw http.ClientException('offline')).check();
    expect(result.state, HealthState.disconnected);
    expect(result.version, isNull);
  });

  test('quá thời gian chờ trả mất kết nối', () async {
    final never = Completer<http.Response>();
    final result = await clientWith(
      (_) => never.future,
      timeout: const Duration(milliseconds: 20),
    ).check();
    expect(result.state, HealthState.disconnected);
  });

  test('JSON hỏng không làm crash', () async {
    for (final body in ['<html>', '[]', '{"status":"ok"}', '{"status":"ok","version":1}']) {
      final result = await clientWith((_) async => http.Response(body, 200)).check();
      expect(result.state, HealthState.disconnected, reason: body);
    }
  });

  test('mã trạng thái lạ trả mất kết nối', () async {
    final result = await clientWith((_) async => http.Response('nope', 404)).check();
    expect(result.state, HealthState.disconnected);
  });
}
