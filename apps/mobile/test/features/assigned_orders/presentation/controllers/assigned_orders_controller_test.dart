import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_orders_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/data/route_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

Map<String, dynamic> order(
  String id,
  String date, {
  String status = 'CONTACTED',
  String time = '10:00',
  String? arrivedAt,
  int failed = 0,
}) => {
  'id': id,
  'code': 'DH$id',
  'status': status,
  'customerName': 'Khách $id',
  'district': 'Quận 3',
  'address': '$id Lê Lợi',
  'ceremonyDate': date,
  'ceremonyTime': time,
  'failedContactCount': failed,
  if (arrivedAt != null)
    'run': {
      'id': 'run-$id',
      'startedAt': '2026-11-11T01:00:00.000Z',
      'arrivedAt': arrivedAt,
      'gpsMeters': 1000,
      'editedMeters': null,
      'gpsState': 'OK',
      'hasPhoto': true,
    },
};

/// Máy chủ giả: đơn đang giữ, tuyến theo ngày (thứ tự cho sẵn), chi tiết một đơn.
class FakeApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  List<Map<String, dynamic>> items = [];
  Map<String, List<String>> routeOrder = {};
  Map<String, String> routeStatus = {};
  Map<String, Map<String, dynamic>> extra = {};
  final requests = <String>[];
  final confirmed = <List<String>>[];
  bool offline = false;

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    requests.add(path);
    if (offline) throw const ConnectionException();
    if (method == 'POST' && path == '/me/route/confirm') {
      final input = body! as Map;
      routeOrder[input['day'] as String] = List<String>.from(input['orderIds'] as List);
      confirmed.add(List<String>.from(input['orderIds'] as List));
      path = '/me/route?day=${input['day']}';
    }
    if (path.startsWith('/me/route?day=')) {
      final day = path.substring('/me/route?day='.length);
      final byId = {for (final item in [...items, ...extra.values]) item['id']: item};
      final ids = routeOrder[day] ?? [for (final item in items) if (item['ceremonyDate'] == day) item['id'] as String];
      return {
        'day': day,
        'company': {'name': 'Công ty Mẫu', 'address': '1 Nguyễn Huệ'},
        'nearMinutes': 60,
        'lateMinutes': 30,
        'status': routeStatus[day] ?? 'CONFIRMED',
        'confirmedAt': (routeStatus[day] ?? 'CONFIRMED') == 'UNCONFIRMED' ? null : '2026-11-10T12:00:00.000Z',
        'reasons': routeStatus[day] == 'NEEDS_RECONFIRM' ? ['Có 1 đơn mới'] : <String>[],
        'stops': [for (final id in ids) byId[id]],
      };
    }
    if (path.startsWith('/me/orders/')) return extra[path.split('/').last];
    return {'items': items, 'serverTime': '2026-11-11T01:00:00Z'};
  }
}

/// Giờ Việt Nam [h]:[m] của ngày [day] tháng 11/2026, biểu diễn bằng UTC.
DateTime vn(int day, int h, [int m = 0]) => DateTime.utc(2026, 11, day, h - 7, m);

void main() {
  late Directory directory;
  late FakeApi api;
  late DateTime now;
  late AssignedOrdersController controller;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('orders_controller_test');
    Hive.init(directory.path);
    final box = await Hive.openBox<dynamic>('assigned_orders', bytes: Uint8List(0));
    api = FakeApi();
    now = vn(11, 8);
    controller = AssignedOrdersController(
      CourierOrdersRepository(api: api, box: box, token: () => 't'),
      now: () => now,
    );
  });
  tearDown(() async {
    controller.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  List<String> ids(Iterable<dynamic> orders) => [for (final order in orders) order.id as String];

  test('hôm nay theo giờ Việt Nam, đơn đã tới đứng đầu theo giờ tới, đơn chưa tới giữ thứ tự tuyến', () async {
    now = vn(11, 6, 30); // 23:30 ngày 10/11 giờ UTC
    api.items = [
      order('1', '2026-11-11', status: 'ARRIVED', arrivedAt: '2026-11-11T02:30:00.000Z'),
      order('2', '2026-11-11'),
      order('3', '2026-11-11', status: 'ARRIVED', arrivedAt: '2026-11-11T02:10:00.000Z'),
      order('4', '2026-11-11'),
      order('5', '2026-11-12'),
    ];
    api.routeOrder['2026-11-11'] = ['1', '2', '3', '4'];
    await controller.refresh();
    expect(controller.todayDay, DateTime(2026, 11, 11));
    expect(ids(controller.today().stops), ['3', '1', '2', '4']);
    expect(controller.today().carryOver, isEmpty);
  });

  test('đơn vừa tới trên máy (chưa gửi) cũng lên đầu theo giờ tới trên máy', () async {
    api.items = [order('1', '2026-11-11'), order('2', '2026-11-11')];
    await controller.refresh();
    controller
      ..statusOf = ((id, server) => id == '2' ? 'ARRIVED' : server)
      ..arrivedAtOf = (id) => id == '2' ? vn(11, 9) : null;
    expect(ids(controller.today().stops), ['2', '1']);
  });

  test('app mở qua nửa đêm: lần tải kế tiếp sang ngày mới', () async {
    api.items = [order('1', '2026-11-11'), order('2', '2026-11-12')];
    await controller.refresh();
    expect(ids(controller.today().stops), ['1']);
    now = vn(12, 0, 5);
    await controller.refresh();
    expect(controller.todayDay, DateTime(2026, 11, 12));
    expect(ids(controller.today().stops), ['2']);
  });

  test('lượt đang chạy trên máy thuộc đơn của hôm trước: tải riêng đơn đó, đặt trên cùng', () async {
    api.items = [order('1', '2026-11-11')];
    api.extra['9'] = order('9', '2026-11-10', status: 'ON_THE_WAY');
    controller
      ..activeOrderId = (() => '9')
      ..statusOf = (id, server) => id == '9' ? 'ON_THE_WAY' : server;
    await controller.refresh();
    expect(api.requests, contains('/me/orders/9'));
    expect(ids(controller.today().carryOver), ['9']);
    expect(ids(controller.today().stops), ['1']);

    controller.activeOrderId = () => null;
    await controller.refresh();
    expect(controller.today().carryOver, isEmpty);
  });

  test('số trên đầu tab Đang giao: chờ giao gồm đang chạy, đã giao, trễ theo giờ hẹn', () async {
    now = vn(11, 9, 20);
    api.items = [
      order('1', '2026-11-11', status: 'COMPLETED', arrivedAt: '2026-11-11T01:30:00.000Z', time: '08:30'),
      order('2', '2026-11-11', status: 'ON_THE_WAY', time: '09:30'),
      order('3', '2026-11-11', time: '09:00'),
      order('4', '2026-11-11', time: '14:00'),
      order('5', '2026-11-12', time: '08:00'),
    ];
    await controller.refresh();
    final counts = controller.deliveryCounts();
    expect((counts.waiting, counts.done, counts.late), (3, 1, 1));
    now = vn(11, 9, 31);
    expect(controller.deliveryCounts().late, 2);
    // Phase 6: Đã giao chỉ đếm Hoàn thành; đơn Đã tới còn ảnh và thu tiền nên vẫn là Chờ giao.
    controller.statusOf = (id, server) => id == '1' ? 'ARRIVED' : server;
    expect(controller.deliveryCounts().done, 0);
    expect(controller.deliveryCounts().waiting, 4);
  });

  test('số trên đầu tab Chờ liên hệ: chờ liên hệ, đã liên hệ, chưa gọi được', () async {
    api.items = [
      order('1', '2026-11-12', status: 'ASSIGNED'),
      order('2', '2026-11-12', status: 'ASSIGNED', failed: 2),
      order('3', '2026-11-12'),
      order('4', '2026-11-11'),
    ];
    await controller.refresh();
    final counts = controller.contactCounts();
    expect((counts.waiting, counts.contacted, counts.notReached), (2, 1, 1));
    expect(controller.contactDay, DateTime(2026, 11, 12));
  });

  test('đã liên hệ chỉ tính đơn từ ngày mai trở đi, đơn hôm nay (kể cả đã giao) nằm bên tab Đang giao', () async {
    api.items = [
      order('1', '2026-11-11', status: 'ARRIVED', arrivedAt: '2026-11-11T01:30:00.000Z'),
      order('2', '2026-11-11', status: 'ON_THE_WAY'),
      order('3', '2026-11-11'),
      order('4', '2026-11-13'),
      order('5', '2026-11-12', status: 'ASSIGNED'),
    ];
    await controller.refresh();
    final counts = controller.contactCounts();
    expect((counts.waiting, counts.contacted, counts.notReached), (1, 1, 0));
    expect(controller.tomorrowPending(), 1);
  });

  test('tuyến các ngày tới: gom đơn đã liên hệ sau hôm nay theo ngày, gần trước, kèm trạng thái chốt', () async {
    api.items = [
      order('1', '2026-11-13'),
      order('2', '2026-11-12'),
      order('3', '2026-11-12'),
      order('4', '2026-11-12', status: 'ASSIGNED'),
      order('5', '2026-11-11'),
    ];
    api.routeStatus['2026-11-12'] = 'UNCONFIRMED';
    await controller.refresh();
    final days = controller.upcoming();
    expect([for (final day in days) (day.day, day.orderCount)], [(DateTime(2026, 11, 12), 2), (DateTime(2026, 11, 13), 1)]);
    expect(days.first.route!.status, RouteStatus.unconfirmed);
    expect(days.last.route!.status, RouteStatus.confirmed);
  });

  test('mất mạng vẫn có trạng thái chốt từ bản lưu; nhận thêm đơn thì sau lần tải là Cần chốt lại', () async {
    api.items = [order('2', '2026-11-12')];
    await controller.refresh();
    api.offline = true;
    await controller.refresh();
    expect(controller.upcoming().single.route!.status, RouteStatus.confirmed);

    api.offline = false;
    api.items = [order('2', '2026-11-12'), order('3', '2026-11-12')];
    api.routeStatus['2026-11-12'] = 'NEEDS_RECONFIRM';
    await controller.refresh();
    final tomorrow = controller.upcoming().single;
    expect(tomorrow.orderCount, 2);
    expect(tomorrow.route!.status, RouteStatus.needsReconfirm);
    expect(tomorrow.route!.reasons, ['Có 1 đơn mới']);
  });

  test('đơn vừa bấm Đã liên hệ trên máy được tính ngay vào ngày đó', () async {
    api.items = [order('2', '2026-11-12'), order('4', '2026-11-12', status: 'ASSIGNED')];
    await controller.refresh();
    controller.markAgreed(controller.orders.firstWhere((item) => item.id == '4'));
    expect(controller.upcoming().single.orderCount, 2);
  });

  test('đổi thứ tự lúc mất mạng: lần tải có mạng kế tiếp gửi thứ tự chờ', () async {
    api.items = [order('1', '2026-11-11'), order('2', '2026-11-11')];
    await controller.refresh();
    api.offline = true;
    await controller.reorderToday(['2', '1']);
    expect(api.confirmed, isEmpty);
    expect(ids(controller.today().stops), ['2', '1']);
    api.offline = false;
    await controller.refresh();
    expect(api.confirmed.single, ['2', '1']);
    expect(ids(controller.today().stops), ['2', '1']);
  });

  test('isFresh: vừa tải xong thì mới, quá hạn hoặc đang xem bản lưu thì không (specs/010 R1)', () async {
    expect(controller.isFresh(const Duration(seconds: 30)), isFalse);
    api.items = [order('1', '2026-11-11')];
    await controller.refresh();
    expect(controller.isFresh(const Duration(seconds: 30)), isTrue);
    now = now.add(const Duration(seconds: 31));
    expect(controller.isFresh(const Duration(seconds: 30)), isFalse);
    await controller.refresh();
    expect(controller.isFresh(const Duration(seconds: 30)), isTrue);
    api.offline = true;
    await controller.refresh();
    expect(controller.isFresh(const Duration(seconds: 30)), isFalse);
  });
}
