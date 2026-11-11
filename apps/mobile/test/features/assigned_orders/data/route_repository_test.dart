import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/route_repository.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

Map<String, dynamic> stop(String id, String time) => {
  'id': id,
  'code': 'DH$id',
  'status': 'ASSIGNED',
  'customerName': 'Khách $id',
  'phones': <String>[],
  'district': 'Quận 1',
  'address': '$id Đường Mẫu',
  'ceremonyDate': '2026-11-12',
  'ceremonyTime': time,
};

Map<String, dynamic> route(List<Map<String, dynamic>> stops, {String status = 'UNCONFIRMED'}) => {
  'day': '2026-11-12',
  'company': {'name': 'Công ty Mẫu', 'address': '1 Nguyễn Huệ'},
  'nearMinutes': 60,
  'status': status,
  'confirmedAt': status == 'UNCONFIRMED' ? null : '2026-11-11T10:00:00.000Z',
  'reasons': status == 'NEEDS_RECONFIRM' ? ['Có 1 đơn mới'] : <String>[],
  'stops': stops,
};

class RouteApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = false;
  bool stale = false;

  /// Số lần chốt tiếp theo bị 409 rồi mới nhận.
  int staleTimes = 0;
  Map<String, dynamic> current = route([stop('000001', '09:00'), stop('000002', '10:00')]);
  final calls = <String>[];
  Object? confirmed;

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    calls.add('$method $path $token');
    if (offline) throw const ConnectionException();
    if (method == 'POST') {
      if (stale) throw const ApiException('ROUTE_STALE', 'Đơn trong ngày đã thay đổi', 409);
      if (staleTimes > 0) {
        staleTimes--;
        throw const ApiException('ROUTE_STALE', 'Đơn trong ngày đã thay đổi', 409);
      }
      confirmed = body;
      return {...current, 'status': 'CONFIRMED', 'confirmedAt': '2026-11-11T11:00:00.000Z'};
    }
    return current;
  }
}

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late RouteApi api;
  late RouteRepository repository;
  final day = DateTime(2026, 11, 12);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('route_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('assigned_orders');
    api = RouteApi();
    repository = RouteRepository(api: api, box: box, token: () => 't');
  });
  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('tải tuyến theo ngày bằng token và đọc đủ thông tin', () async {
    final loaded = await repository.load(day);
    expect(api.calls.single, 'GET /me/route?day=2026-11-12 t');
    expect(loaded.companyAddress, '1 Nguyễn Huệ');
    expect(loaded.nearMinutes, 60);
    expect(loaded.status, RouteStatus.unconfirmed);
    expect(loaded.stops.map((order) => order.id), ['000001', '000002']);
    expect(loaded.isCached, isFalse);
  });

  test('lưu bản sao, mất mạng thì trả bản sao', () async {
    await repository.load(day);
    api.offline = true;
    final cached = await repository.load(day);
    expect(cached.isCached, isTrue);
    expect(cached.fetchedAt, isNotNull);
    expect(cached.stops, hasLength(2));
  });

  test('mất mạng mà chưa có bản sao thì báo lỗi kết nối', () async {
    api.offline = true;
    expect(() => repository.load(day), throwsA(isA<ConnectionException>()));
  });

  test('chốt gửi đúng thứ tự và cập nhật bản sao', () async {
    final result = await repository.confirm(day, ['000002', '000001']);
    expect(api.confirmed, {
      'day': '2026-11-12',
      'orderIds': ['000002', '000001'],
    });
    expect(result.outcome, ConfirmOutcome.confirmed);
    expect(result.route!.status, RouteStatus.confirmed);
    api.offline = true;
    expect((await repository.load(day)).status, RouteStatus.confirmed);
  });

  test('409 thì tải lại tuyến mới nhất', () async {
    api.stale = true;
    api.current = route([stop('000001', '09:00'), stop('000002', '10:00'), stop('000003', '11:00')], status: 'NEEDS_RECONFIRM');
    final result = await repository.confirm(day, ['000002', '000001']);
    expect(result.outcome, ConfirmOutcome.stale);
    expect(result.route!.stops, hasLength(3));
    expect(result.route!.reasons, ['Có 1 đơn mới']);
    expect(result.route!.status, RouteStatus.needsReconfirm);
  });

  test('mất mạng khi chốt thì báo cần mạng, không đổi bản sao', () async {
    await repository.load(day);
    api.offline = true;
    final result = await repository.confirm(day, ['000002', '000001']);
    expect(result.outcome, ConfirmOutcome.offline);
    expect(result.route, isNull);
    expect((await repository.load(day)).status, RouteStatus.unconfirmed);
  });

  group('lưu thứ tự trong ngày (đổi thứ tự lúc đang giao)', () {
    List<String> ids(CourierRoute route) => [for (final stop in route.stops) stop.id];
    const key = 'pendingOrder:2026-11-12';

    test('có mạng: gửi ngay, không giữ thứ tự chờ', () async {
      expect(await repository.saveOrder(day, ['000002', '000001']), SaveOrderOutcome.saved);
      expect((api.confirmed! as Map)['orderIds'], ['000002', '000001']);
      expect(box.get(key), isNull);
    });

    test('mất mạng: giữ thứ tự chờ, đọc tuyến (bản lưu hay máy chủ) đều theo thứ tự đó', () async {
      await repository.load(day);
      api.offline = true;
      expect(await repository.saveOrder(day, ['000002', '000001']), SaveOrderOutcome.offline);
      expect(box.get(key), ['000002', '000001']);
      expect(ids(await repository.load(day)), ['000002', '000001']);
      api.offline = false;
      expect(ids(await repository.load(day)), ['000002', '000001']);
    });

    test('có mạng lại thì gửi thứ tự chờ rồi xóa', () async {
      api.offline = true;
      await repository.saveOrder(day, ['000002', '000001']);
      api.offline = false;
      await repository.flushPending();
      expect((api.confirmed! as Map)['orderIds'], ['000002', '000001']);
      expect(box.get(key), isNull);
    });

    test('tuyến đổi trong lúc đó (409): giữ thứ tự tương đối, đơn mới nối cuối, gửi lại một lần', () async {
      api.staleTimes = 1;
      api.current = route([stop('000001', '09:00'), stop('000003', '11:00'), stop('000002', '10:00')]);
      expect(await repository.saveOrder(day, ['000002', '000001']), SaveOrderOutcome.saved);
      expect((api.confirmed! as Map)['orderIds'], ['000002', '000001', '000003']);
      expect(box.get(key), isNull);
    });

    test('409 hai lần liền thì bỏ thứ tự chờ, trả về tuyến của máy chủ', () async {
      api.staleTimes = 2;
      expect(await repository.saveOrder(day, ['000002', '000001']), SaveOrderOutcome.stale);
      expect(box.get(key), isNull);
    });
  });
}
