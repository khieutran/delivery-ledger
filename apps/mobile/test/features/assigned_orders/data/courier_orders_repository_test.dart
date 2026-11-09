import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_orders_repository.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class OrdersApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = false;
  bool notFound = false;
  List<Map<String, dynamic>> items = [];
  String? seenToken;
  final posts = <String, Object?>{};
  bool cancelled = false;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    seenToken = token;
    if (offline) throw const ConnectionException();
    if (method == 'POST') {
      if (cancelled) throw const ApiException('ORDER_CANCELLED', 'Đơn đã bị hủy', 409);
      if (notFound) throw const ApiException('ORDER_NOT_FOUND', 'Không có đơn', 404);
      posts[path] = body;
      return {'id': 'a', 'status': 'NEW'};
    }
    if (notFound && path != '/me/orders') throw const ApiException('ORDER_NOT_FOUND', 'Không có đơn', 404);
    if (path == '/me/orders') return {'items': items, 'serverTime': '2026-11-08T02:00:00Z'};
    return items.singleWhere((item) => item['id'] == path.split('/').last);
  }
}

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late OrdersApi api;
  late CourierOrdersRepository repository;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('orders_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('assigned_orders');
    api = OrdersApi();
    repository = CourierOrdersRepository(api: api, box: box, token: () => 'test-token');
  });
  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('tải bằng token và lưu JSON cùng thời điểm để xem khi mất mạng', () async {
    api.items = [
      {
        'id': 'a',
        'code': 'A',
        'status': 'ASSIGNED',
        'customerName': 'Khách Giả',
        'phones': <String>[],
        'district': 'Quận 1',
        'address': 'Địa chỉ giả',
        'ceremonyDate': '2026-11-12',
        'ceremonyTime': '09:00',
        'packageName': 'Gói A',
        'templateName': 'Mẫu A',
        'items': <dynamic>[],
        'depositVnd': 0,
        'gifts': <dynamic>[],
        'note': '',
        'failedContactCount': 0,
        'contacts': <dynamic>[],
      },
    ];
    final fresh = await repository.load();
    expect(api.seenToken, 'test-token');
    expect(fresh.orders.single.id, 'a');
    expect(box.get('snapshot')['fetchedAt'], isA<String>());
    api.offline = true;
    final cached = await repository.load();
    expect(cached.isCached, isTrue);
    expect(cached.fetchedAt, fresh.fetchedAt);
    expect(cached.orders.single.id, 'a');
  });

  test('đơn bị lấy lại biến khỏi bản sao và đăng xuất xóa box', () async {
    api.items = [
      {'id': 'a', 'ceremonyDate': '2026-11-12'},
    ];
    await repository.load();
    api.items = [];
    expect((await repository.load()).orders, isEmpty);
    await repository.clear();
    expect(box.isEmpty, isTrue);
  });

  test('chi tiết dùng API; chỉ dùng bản sao khi mất mạng, không che lỗi 404', () async {
    api.items = [
      {'id': 'a', 'code': 'A', 'ceremonyDate': '2026-11-12'},
    ];
    await repository.load();
    expect((await repository.detail('a')).code, 'A');
    api.offline = true;
    expect((await repository.detail('a')).id, 'a');
    api.offline = false;
    api.notFound = true;
    await expectLater(repository.detail('a'), throwsA(isA<ApiException>()));
  });

  group('từ chối đơn', () {
    test('gửi lý do lên máy chủ và bỏ đơn khỏi bản sao', () async {
      api.items = [
        {'id': 'a', 'code': 'A', 'customerName': 'Khách A', 'ceremonyDate': '2026-11-12'},
        {'id': 'b', 'code': 'B', 'customerName': 'Khách B', 'ceremonyDate': '2026-11-12'},
      ];
      await repository.load();
      expect(await repository.reject('a', 'Trùng giờ'), RejectOutcome.done);
      expect(api.posts['/me/orders/a/reject'], {'reason': 'Trùng giờ'});
      expect(repository.cached!.orders.map((order) => order.id), ['b']);
    });

    test('mất mạng thì báo cần mạng và không đổi gì', () async {
      api.items = [
        {'id': 'a', 'code': 'A', 'customerName': 'Khách A', 'ceremonyDate': '2026-11-12'},
      ];
      await repository.load();
      api.offline = true;
      expect(await repository.reject('a', 'Trùng giờ'), RejectOutcome.offline);
      expect(repository.cached!.orders, hasLength(1));
    });

    test('đơn không còn của mình hoặc đã hủy thì bỏ đơn', () async {
      api.items = [
        {'id': 'a', 'code': 'A', 'customerName': 'Khách A', 'ceremonyDate': '2026-11-12'},
      ];
      await repository.load();
      api.cancelled = true;
      expect(await repository.reject('a', 'Trùng giờ'), RejectOutcome.gone);
      expect(repository.cached!.orders, isEmpty);
    });
  });
}
