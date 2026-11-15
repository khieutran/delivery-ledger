import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:so_giao_hang_core/src/network/api_client.dart';

void main() {
  test('sends bearer token and JSON body', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response('{"id":"sample"}', 200, headers: {'content-type': 'application/json'});
    });
    final api = HttpApiClient(baseUrl: 'http://localhost:3000', client: client);
    final result = await api.request('POST', '/me/password', token: 'fake-session', body: {'newPassword': 'Example@123'});
    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'http://localhost:3000/me/password');
    expect(sent.headers['authorization'], 'Bearer fake-session');
    expect(sent.headers['content-type'], contains('application/json'));
    expect(sent.body, contains('Example@123'));
    expect(result, {'id': 'sample'});
  });

  test('decodes API errors with code and Vietnamese message', () async {
    final api = HttpApiClient(
      baseUrl: 'http://localhost:3000',
      client: MockClient((_) async => http.Response.bytes(utf8.encode('{"code":"WRONG_APP","message":"Tài khoản không dùng được ở ứng dụng này"}'), 403)),
    );
    await expectLater(
      api.request('GET', '/me'),
      throwsA(isA<ApiException>()
          .having((error) => error.code, 'code', 'WRONG_APP')
          .having((error) => error.message, 'message', contains('Tài khoản'))),
    );
  });

  test('turns network errors and timeouts into ConnectionException', () async {
    final offline = HttpApiClient(
      baseUrl: 'http://localhost:3000',
      client: MockClient((_) async => throw const SocketException('offline')),
    );
    await expectLater(offline.request('GET', '/me'), throwsA(isA<ConnectionException>()));

    final pending = Completer<http.Response>();
    final slow = HttpApiClient(
      baseUrl: 'http://localhost:3000',
      client: MockClient((_) => pending.future),
      timeout: const Duration(milliseconds: 20),
    );
    await expectLater(slow.request('GET', '/me'), throwsA(isA<ConnectionException>()));
  });

  test('calls onUnauthorized once for HTTP 401', () async {
    var calls = 0;
    final api = HttpApiClient(
      baseUrl: 'http://localhost:3000',
      client: MockClient((_) async => http.Response.bytes(utf8.encode('{"code":"UNAUTHENTICATED","message":"Phiên đã hết hạn"}'), 401)),
      onUnauthorized: () => calls++,
    );
    await expectLater(api.request('GET', '/me', token: 'stale-token'), throwsA(isA<ApiException>()));
    expect(calls, 1);
  });

  test('tải dữ liệu nhị phân (ảnh) kèm token, lỗi thì báo như request', () async {
    late http.Request sent;
    final api = HttpApiClient(
      baseUrl: 'http://api.test',
      client: MockClient((request) async {
        sent = request;
        if (request.url.path == '/runs/r1/photo') return http.Response.bytes([0xff, 0xd8, 0xff, 0xd9], 200);
        return http.Response.bytes(utf8.encode('{"code":"RUN_NOT_FOUND","message":"Không có lượt chạy này"}'), 404);
      }),
    );
    expect(await api.bytes('/runs/r1/photo', token: 't'), [0xff, 0xd8, 0xff, 0xd9]);
    expect(sent.headers['authorization'], 'Bearer t');
    await expectLater(
      api.bytes('/runs/r2/photo', token: 't'),
      throwsA(isA<ApiException>().having((error) => error.code, 'code', 'RUN_NOT_FOUND')),
    );
  });

  test('lỗi có trường field thì giữ lại để hiện dưới đúng ô', () async {
    final api = HttpApiClient(
      baseUrl: 'http://localhost:3000',
      client: MockClient(
        (_) async => http.Response.bytes(
          utf8.encode('{"code":"VALIDATION_ERROR","message":"Số điện thoại cần 10 chữ số, bắt đầu bằng 0","field":"phone"}'),
          400,
        ),
      ),
    );
    await expectLater(
      api.request('PUT', '/settings', body: const {}),
      throwsA(isA<ApiException>().having((e) => e.field, 'field', 'phone').having((e) => e.statusCode, 'status', 400)),
    );
  });
}
