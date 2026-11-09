import 'dart:typed_data';
import 'dart:io';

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
  int loads = 0;
  List<Map<String, dynamic>> items = [];
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    loads++;
    if (offline) throw const ConnectionException();
    return {'items': items, 'serverTime': '2026-11-08T02:00:00Z'};
  }
}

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

  Future<void> show(WidgetTester tester, {Size size = const Size(390, 844), double scale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: AssignedOrdersScreen(controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('nhóm theo ngày, hiện chữ trạng thái và số lần chưa gọi được', (tester) async {
    api.items = [
      {
        'id': 'a',
        'code': 'A',
        'status': 'ASSIGNED',
        'customerName': 'Khách A',
        'ceremonyDate': '2026-11-12',
        'failedContactCount': 2,
      },
      {'id': 'b', 'code': 'B', 'status': 'CONTACTED', 'customerName': 'Khách B', 'ceremonyDate': '2026-11-13'},
    ];
    await show(tester);
    expect(find.textContaining('12/11/2026'), findsWidgets);
    final badge = find.byKey(const Key('order-status'));
    expect(find.descendant(of: badge, matching: find.text('Đã chia')), findsOneWidget);
    expect(find.descendant(of: badge, matching: find.text('Đã liên hệ')), findsOneWidget);
    // Ô đếm trên đầu trang: 1 đã chia, 1 đã liên hệ, 1 đơn chưa gọi được.
    for (final key in ['stat-assigned', 'stat-contacted', 'stat-not-reached']) {
      expect(find.descendant(of: find.byKey(Key(key)), matching: find.text('1')), findsOneWidget);
    }
    expect(find.textContaining('2 lần chưa gọi được'), findsOneWidget);
    await tester.fling(find.byType(Scrollable).first, const Offset(0, 300), 1000);
    await tester.pumpAndSettle();
    expect(api.loads, greaterThan(1));
  });

  testWidgets('mất mạng có thời điểm bản sao; không có bản sao hiện lỗi', (tester) async {
    api.items = [
      {'id': 'a', 'code': 'A', 'customerName': 'Khách A', 'ceremonyDate': '2026-11-12'},
    ];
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
    expect(find.textContaining('Chưa có đơn'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
