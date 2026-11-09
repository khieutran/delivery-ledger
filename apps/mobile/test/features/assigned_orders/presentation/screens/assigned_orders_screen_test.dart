import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_orders_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/screens/assigned_orders_screen.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class ListApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = false;
  bool rejectOffline = false;
  int loads = 0;
  List<Map<String, dynamic>> items = [];
  final rejected = <String, Object?>{};
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (method == 'POST' && path.endsWith('/reject')) {
      if (rejectOffline) throw const ConnectionException();
      rejected[path] = body;
      return {'status': 'NEW'};
    }
    loads++;
    if (offline) throw const ConnectionException();
    if (path.startsWith('/me/route?day=')) {
      final day = path.substring('/me/route?day='.length);
      final stops = items.where((item) => item['ceremonyDate'] == day).toList()
        ..sort((a, b) => (a['ceremonyTime'] as String).compareTo(b['ceremonyTime'] as String));
      return {
        'day': day,
        'company': {'name': 'Công ty Mẫu', 'address': '1 Nguyễn Huệ'},
        'nearMinutes': 60,
        'status': 'UNCONFIRMED',
        'confirmedAt': null,
        'reasons': <String>[],
        'stops': stops,
      };
    }
    return {'items': items, 'serverTime': '2026-11-11T02:00:00Z'};
  }
}

Map<String, dynamic> order(
  String id,
  String date, {
  String status = 'ASSIGNED',
  String time = '09:00',
  int failed = 0,
}) => {
  'id': id,
  'code': 'DH$id',
  'status': status,
  'customerName': 'Khách $id',
  'district': 'Thủ Đức',
  'address': '12 Đường Mẫu',
  'ceremonyDate': date,
  'ceremonyTime': time,
  'packageName': 'Gói 1',
  'failedContactCount': failed,
};

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late ListApi api;
  late AssignedOrdersController controller;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('list_widget_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('assigned_orders', bytes: Uint8List(0));
    api = ListApi();
    controller = AssignedOrdersController(CourierOrdersRepository(api: api, box: box, token: () => 't'));
  });
  tearDown(() async {
    controller.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<void> show(WidgetTester tester, {Size size = const Size(390, 844), double scale = 1, DateTime? date}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: AssignedOrdersScreen(controller: controller, initialDate: date, today: () => DateTime(2026, 11, 11)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Chờ liên hệ chỉ có đơn chưa liên hệ, sát ngày nhất lên đầu, có Gọi và Từ chối', (tester) async {
    api.items = [
      order('3', '2026-11-14'),
      order('1', '2026-11-12', time: '14:00', failed: 2),
      order('2', '2026-11-12', time: '08:00'),
      order('9', '2026-11-12', status: 'CONTACTED'),
    ];
    await show(tester);
    expect(find.text('Chờ liên hệ (3)'), findsOneWidget);
    final names = tester.widgetList<Text>(find.textContaining(RegExp(r'^Khách \d$'))).map((text) => text.data).toList();
    expect(names, ['Khách 2', 'Khách 1', 'Khách 3']);
    expect(find.textContaining('2 lần chưa gọi được'), findsOneWidget);
    expect(find.byKey(const Key('card-call-2')), findsOneWidget);
    expect(find.byKey(const Key('card-reject-2')), findsOneWidget);
    // Ô đếm: 3 đã chia, 1 đã liên hệ, 1 chưa gọi được.
    for (final (key, value) in [('stat-assigned', '3'), ('stat-contacted', '1'), ('stat-not-reached', '1')]) {
      expect(find.descendant(of: find.byKey(Key(key)), matching: find.text(value)), findsOneWidget);
    }
  });

  testWidgets('Theo ngày mặc định ngày mai, có cả đơn đã liên hệ', (tester) async {
    api.items = [order('1', '2026-11-12'), order('9', '2026-11-12', status: 'CONTACTED'), order('3', '2026-11-14')];
    await show(tester);
    await tester.tap(find.byKey(const Key('segment-day')));
    await tester.pumpAndSettle();
    expect(find.textContaining('12/11/2026'), findsWidgets);
    expect(find.text('Khách 1'), findsOneWidget);
    expect(find.text('Khách 9'), findsOneWidget);
    expect(find.text('Khách 3'), findsNothing);
    final badge = find.byKey(const Key('order-status'));
    expect(find.descendant(of: badge, matching: find.text('Đã liên hệ')), findsOneWidget);
    // Mục Theo ngày là tuyến trong ngày: chặng đầu từ công ty, có Chốt tuyến.
    expect(find.text('Từ Công ty Mẫu'), findsOneWidget);
    expect(find.byKey(const Key('route-confirm')), findsOneWidget);
  });

  testWidgets('mở từ thông báo một ngày thì vào mục Theo ngày của ngày đó', (tester) async {
    api.items = [order('3', '2026-11-14'), order('1', '2026-11-12')];
    await show(tester, date: DateTime(2026, 11, 14));
    expect(find.text('Khách 3'), findsOneWidget);
    expect(find.text('Khách 1'), findsNothing);
  });

  testWidgets('từ chối trên thẻ: gõ lý do, đơn biến khỏi danh sách', (tester) async {
    api.items = [order('1', '2026-11-12'), order('2', '2026-11-13')];
    await show(tester);
    await tester.tap(find.byKey(const Key('card-reject-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('reject-reason')), 'Trùng giờ đơn khác');
    await tester.pump();
    api.items = [order('2', '2026-11-13')];
    await tester.tap(find.byKey(const Key('reject-confirm')));
    await tester.pumpAndSettle();
    expect(api.rejected['/me/orders/1/reject'], {'reason': 'Trùng giờ đơn khác'});
    expect(find.text('Khách 1'), findsNothing);
    expect(find.text('Đã trả đơn DH1 về quản lý.'), findsOneWidget);
  });

  testWidgets('từ chối khi mất mạng thì báo cần mạng, đơn vẫn còn', (tester) async {
    api.items = [order('1', '2026-11-12')];
    await show(tester);
    api.rejectOffline = true;
    await tester.tap(find.byKey(const Key('card-reject-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('reject-reason')), 'Trùng giờ đơn khác');
    await tester.pump();
    await tester.tap(find.byKey(const Key('reject-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Cần có mạng để trả đơn. Thử lại khi có mạng.'), findsOneWidget);
    expect(find.text('Khách 1'), findsOneWidget);
  });

  testWidgets('mất mạng có thời điểm bản sao; không có bản sao hiện lỗi', (tester) async {
    api.items = [order('1', '2026-11-12')];
    await controller.refresh();
    api.offline = true;
    await show(tester);
    expect(find.textContaining('Đang xem dữ liệu lúc'), findsOneWidget);
    await box.clear();
    controller = AssignedOrdersController(CourierOrdersRepository(api: api, box: box, token: () => 't'));
    await show(tester);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('trống và màn 320 điểm chữ 1,5 không tràn', (tester) async {
    await show(tester, size: const Size(320, 568), scale: 1.5);
    expect(find.textContaining('Không còn đơn chờ liên hệ'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('thẻ có nút không tràn ở màn 320 điểm chữ 1,5', (tester) async {
    api.items = [order('1', '2026-11-12', failed: 1)];
    await show(tester, size: const Size(320, 568), scale: 1.5);
    expect(tester.takeException(), isNull);
  });
}
