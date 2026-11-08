import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/contact_queue.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class ContactApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  Object? failure;
  final bodies = <Map<String, dynamic>>[];
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (failure != null) throw failure!;
    expect(method, 'POST');
    expect(path, '/me/orders/order-1/contacts');
    expect(token, 'test-token');
    bodies.add(Map<String, dynamic>.from(body! as Map));
    return {'id': 'server-contact'};
  }
}

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late ContactApi api;
  late ContactQueue queue;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('contacts_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('pending_contacts');
    api = ContactApi();
    queue = ContactQueue(api: api, box: box, token: () => 'test-token', retryDelay: const Duration(milliseconds: 10));
  });
  tearDown(() async {
    queue.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('mất mạng giữ bản ghi, gửi lại cùng clientId rồi xóa', () async {
    api.failure = const ConnectionException();
    await queue.record(orderId: 'order-1', result: 'REACHED', phone: '0900000000', note: 'Đã hẹn giờ');
    expect(queue.hasPending('order-1'), isTrue);
    final id = queue.pending.single.clientId;
    expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
    api.failure = null;
    await queue.sync();
    expect(api.bodies.single['clientId'], id);
    expect(queue.hasPending('order-1'), isFalse);
    await queue.sync();
    expect(api.bodies.length, 1);
  });

  for (final status in [404, 409]) {
    test('$status bỏ bản ghi và báo đơn không còn được ghi', () async {
      api.failure = const ConnectionException();
      await queue.record(orderId: 'order-1', result: 'NOT_REACHED', phone: '0900000000');
      api.failure = ApiException('ORDER_CANCELLED', 'Đơn đã hủy', status);
      final rejected = await queue.sync();
      expect(rejected, ['order-1']);
      expect(queue.hasPending('order-1'), isFalse);
    });
  }

  test('tự gửi bản ghi chờ khi mạng quay lại', () async {
    api.failure = const ConnectionException();
    await queue.record(orderId: 'order-1', result: 'REACHED', phone: '0900000000');
    expect(queue.hasPending('order-1'), isTrue);
    api.failure = null;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(queue.hasPending('order-1'), isFalse);
    expect(api.bodies, hasLength(1));
  });
}
