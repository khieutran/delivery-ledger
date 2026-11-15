import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:so_giao_hang_core/src/network/api_client.dart';

void main() {
  final bytes = Uint8List.fromList([0xff, 0xd8, 0xff, 0x00, 0xff, 0xd9]);

  test('gửi thân nhị phân với Content-Type và token, trả JSON khi 201', () async {
    late http.Request sent;
    final api = HttpApiClient(
      baseUrl: 'http://localhost:3000',
      client: MockClient((request) async {
        sent = request;
        return http.Response('{"id":"p1","contentType":"image/jpeg","sizeBytes":6}', 201);
      }),
    );
    final result = await api.upload('/templates/t1/photos', bytes, 'image/jpeg', token: 'fake-session');
    expect(sent.method, 'POST');
    expect(sent.url.toString(), 'http://localhost:3000/templates/t1/photos');
    expect(sent.headers['content-type'], 'image/jpeg');
    expect(sent.headers['authorization'], 'Bearer fake-session');
    expect(sent.bodyBytes, bytes);
    expect(result, {'id': 'p1', 'contentType': 'image/jpeg', 'sizeBytes': 6});
  });

  for (final (status, code) in [(400, 'PHOTO_INVALID'), (409, 'PHOTO_LIMIT'), (413, 'PHOTO_TOO_LARGE')]) {
    test('lỗi $status ném ApiException mã $code', () async {
      final api = HttpApiClient(
        baseUrl: 'http://localhost:3000',
        client: MockClient(
          (_) async => http.Response.bytes(utf8.encode('{"code":"$code","message":"Ảnh không hợp lệ"}'), status),
        ),
      );
      await expectLater(
        api.upload('/templates/t1/photos', bytes, 'image/png', token: 't'),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', code).having((e) => e.statusCode, 'status', status)),
      );
    });
  }

  test('mất mạng ném ConnectionException', () async {
    final api = HttpApiClient(
      baseUrl: 'http://localhost:3000',
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    await expectLater(api.upload('/x', bytes, 'image/png'), throwsA(isA<ConnectionException>()));
  });
}
