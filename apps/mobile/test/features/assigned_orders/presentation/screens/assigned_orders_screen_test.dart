import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/contact_queue.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_orders_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/data/late_reminders.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_queue.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/run_controller.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/screens/assigned_orders_screen.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/screens/today_view.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/assigned_order_card.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/orders_header.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../support/run_fakes.dart';
import '../../data/late_reminders_test.dart' show FakeScheduler;

class ListApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = false;
  bool rejectOffline = false;
  int loads = 0;
  List<Map<String, dynamic>> items = [];
  final rejected = <String, Object?>{};
  /// Thứ tự đơn được đồng ý trên máy chủ.
  final agreed = <String>[];
  List<String>? confirmed;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (method == 'POST' && path.endsWith('/contacts')) {
      if (offline) throw const ConnectionException();
      final id = path.split('/')[3];
      if ((body! as Map)['result'] == 'REACHED') {
        items = [for (final item in items) item['id'] == id ? {...item, 'status': 'CONTACTED'} : item];
        agreed.add(id);
      }
      return {'id': id};
    }
    if (method == 'POST' && path == '/me/route/confirm') {
      confirmed = List<String>.from((body! as Map)['orderIds'] as List);
      path = '/me/route?day=${(body as Map)['day']}';
    }
    if (method == 'POST' && path.endsWith('/reject')) {
      if (rejectOffline) throw const ConnectionException();
      rejected[path] = body;
      return {'status': 'NEW'};
    }
    loads++;
    if (offline) throw const ConnectionException();
    if (path.startsWith('/me/route?day=')) {
      final day = path.substring('/me/route?day='.length);
      int rank(Map<String, dynamic> item) => agreed.indexOf(item['id'] as String);
      final stops = items.where((item) => item['ceremonyDate'] == day && item['status'] == 'CONTACTED').toList()
        ..sort((a, b) => rank(a).compareTo(rank(b)));
      return {
        'day': day,
        'company': {'name': 'Công ty Mẫu', 'address': '1 Nguyễn Huệ'},
        'nearMinutes': 60,
        'lateMinutes': 45,
        'status': confirmed == null ? 'UNCONFIRMED' : 'CONFIRMED',
        'confirmedAt': confirmed == null ? null : '2026-11-11T13:05:00.000Z',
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
  String address = '12 Đường Mẫu',
}) => {
  'id': id,
  'code': 'DH$id',
  'status': status,
  'customerName': 'Khách $id',
  'district': 'Thủ Đức',
  'address': address,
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
  late List<Uri> opened;
  setUp(() async {
    opened = [];
    directory = await Directory.systemTemp.createTemp('list_widget_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('assigned_orders', bytes: Uint8List(0));
    api = ListApi();
    final contacts = await Hive.openBox<dynamic>('pending_contacts', bytes: Uint8List(0));
    controller = AssignedOrdersController(
      CourierOrdersRepository(api: api, box: box, token: () => 't'),
      queue: ContactQueue(api: api, box: contacts, token: () => 't'),
      now: () => DateTime.utc(2026, 11, 11, 1),
    );
  });
  tearDown(() async {
    controller.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<void> show(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double scale = 1,
    DateTime? date,
    RunController? runs,
    bool pending = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          // Thẻ trễ chớp liên tục; hiệu ứng có test riêng, ở đây tắt để pumpAndSettle dừng được.
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale), disableAnimations: true),
          child: AssignedOrdersScreen(
            controller: controller,
            initialDate: date,
            runs: runs,
            launch: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (pending) {
      await tester.tap(find.byKey(const Key('tab-pending')));
      await tester.pumpAndSettle();
    }
  }

  Finder stat(String key, String value) => find.descendant(of: find.byKey(Key(key)), matching: find.text(value));

  testWidgets('Chờ liên hệ chỉ có đơn chưa liên hệ, sát ngày nhất lên đầu, có Gọi và Từ chối', (tester) async {
    api.items = [
      order('3', '2026-11-14'),
      order('1', '2026-11-12', time: '14:00', failed: 2),
      order('2', '2026-11-12', time: '08:00'),
      order('9', '2026-11-12', status: 'CONTACTED'),
    ];
    await show(tester, size: const Size(390, 1600));
    expect(find.text('Chờ liên hệ (3)'), findsOneWidget);
    final names = tester.widgetList<Text>(find.textContaining(RegExp(r'^Khách \d$'))).map((text) => text.data).toList();
    expect(names, ['Khách 2', 'Khách 1', 'Khách 3']);
    expect(find.textContaining('2 lần chưa gọi được'), findsOneWidget);
    expect(find.byKey(const Key('card-call-2')), findsOneWidget);
    expect(find.byKey(const Key('card-reject-2')), findsOneWidget);
    expect(find.byKey(const Key('card-agree-2')), findsOneWidget);
    expect(find.byKey(const Key('card-directions-2')), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('order-card')), matching: find.text('Đã chia')),
      findsNothing,
      reason: 'thẻ chờ thay chữ trạng thái bằng icon gọi',
    );
    // Ô đếm: 3 chờ liên hệ, 1 đã liên hệ, 1 chưa gọi được; không còn chữ Đã chia.
    for (final (key, value) in [('stat-pending', '3'), ('stat-contacted', '1'), ('stat-not-reached', '1')]) {
      expect(stat(key, value), findsOneWidget);
    }
    expect(find.text('Đã chia'), findsNothing);
  });

  testWidgets('mở vào tab Đang giao (bên trái) của hôm nay; số trên đầu đổi theo tab', (tester) async {
    api.agreed.addAll(['4', '5']);
    api.items = [
      order('4', '2026-11-11', status: 'CONTACTED', time: '07:30'),
      order('5', '2026-11-11', status: 'CONTACTED', time: '14:00'),
      order('1', '2026-11-12'),
    ];
    await show(tester, pending: false);
    expect(tester.getTopLeft(find.byKey(const Key('tab-delivery'))).dx,
        lessThan(tester.getTopLeft(find.byKey(const Key('tab-pending'))).dx));
    expect(find.text('Giao hàng (2)'), findsOneWidget);
    expect(find.text('Chờ liên hệ (1)'), findsOneWidget);
    expect(find.byKey(const Key('delivery-card-4')), findsOneWidget);
    expect(find.byKey(const Key('day-picker')), findsNothing);
    expect(find.descendant(of: find.byType(OrdersHeader), matching: find.text('11/11/2026')), findsOneWidget);
    // 08:00 giờ Việt Nam: đơn 07:30 đã trễ.
    for (final (key, value) in [('stat-waiting', '2'), ('stat-done', '0'), ('stat-late', '1')]) {
      expect(stat(key, value), findsOneWidget);
    }
    await tester.tap(find.byKey(const Key('tab-pending')));
    await tester.pumpAndSettle();
    // Tab Chờ liên hệ lo cho ngày kế tiếp: ô ngày ghi ngày mai, đơn hôm nay không tính vào Đã liên hệ.
    expect(find.descendant(of: find.byType(OrdersHeader), matching: find.text('12/11/2026')), findsOneWidget);
    for (final (key, value) in [('stat-pending', '1'), ('stat-contacted', '0'), ('stat-not-reached', '0')]) {
      expect(stat(key, value), findsOneWidget);
    }
    expect(find.byKey(const Key('stat-late')), findsNothing);
  });

  testWidgets('quay lại màn Giao Hàng thì về tab Đang giao', (tester) async {
    api.items = [order('1', '2026-11-12')];
    await show(tester);
    expect(find.byKey(const Key('card-agree-1')), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await show(tester, pending: false);
    expect(find.text('Hôm nay chưa có đơn giao'), findsOneWidget);
  });

  testWidgets('Đã liên hệ đưa đơn lên cuối tuyến, thẻ chờ kế tiếp đi từ đơn đó', (tester) async {
    api.items = [
      order('1', '2026-11-12', time: '09:00', address: '1 Lê Lợi'),
      order('2', '2026-11-12', time: '10:00', address: '2 Lê Lợi'),
      order('3', '2026-11-14', address: '3 Lê Lợi'),
    ];
    await show(tester, size: const Size(390, 1600));
    await tester.tap(find.byKey(const Key('card-directions-1')));
    expect(opened.last.queryParameters['origin'], '1 Nguyễn Huệ');
    expect(find.text('Chỉ đường từ Công ty Mẫu'), findsNWidgets(3));

    await tester.tap(find.byKey(const Key('card-agree-1')));
    await tester.pumpAndSettle();
    expect(find.text('Khách 1'), findsNothing);
    expect(find.textContaining('DH1 đã lên tuyến'), findsOneWidget);
    await tester.tap(find.byKey(const Key('card-directions-2')));
    expect(opened.last.queryParameters['origin'], '1 Lê Lợi, Thủ Đức, TP. Hồ Chí Minh');
    // Đơn ngày khác vẫn đi từ công ty.
    await tester.tap(find.byKey(const Key('card-directions-3')));
    expect(opened.last.queryParameters['origin'], '1 Nguyễn Huệ');
  });

  testWidgets('mất mạng vẫn bấm Đã liên hệ được: đơn lên tuyến kèm Chưa đồng bộ', (tester) async {
    api.items = [
      order('1', '2026-11-12', time: '09:00', address: '1 Lê Lợi'),
      order('2', '2026-11-12', time: '10:00', address: '2 Lê Lợi'),
    ];
    await show(tester);
    api.offline = true;
    await tester.tap(find.byKey(const Key('card-agree-1')));
    await tester.pumpAndSettle();
    expect(find.text('Khách 1'), findsNothing);
    expect(find.textContaining('chưa đồng bộ'), findsOneWidget);
    await tester.tap(find.byKey(const Key('card-directions-2')));
    expect(opened.last.queryParameters['origin'], '1 Lê Lợi, Thủ Đức, TP. Hồ Chí Minh');
    controller.queue!.dispose();
  });

  testWidgets('mở từ thông báo: ngày hôm nay vào Đang giao, ngày khác vào Chờ liên hệ', (tester) async {
    api.agreed.add('3');
    api.items = [order('3', '2026-11-11', status: 'CONTACTED'), order('1', '2026-11-12')];
    await show(tester, date: DateTime(2026, 11, 11), pending: false);
    expect(find.byKey(const Key('delivery-card-3')), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await show(tester, date: DateTime(2026, 11, 12), pending: false);
    expect(find.byKey(const Key('card-agree-1')), findsOneWidget);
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
    // Mở lại app: controller mới đọc bản lưu, chưa tải lần nào nên màn tự tải (và gặp mất mạng).
    controller.dispose();
    controller = AssignedOrdersController(
      CourierOrdersRepository(api: api, box: box, token: () => 't'),
      now: () => DateTime.utc(2026, 11, 11, 1),
    );
    await show(tester);
    expect(find.textContaining('Đang xem dữ liệu lúc'), findsOneWidget);
    await box.clear();
    controller = AssignedOrdersController(
      CourierOrdersRepository(api: api, box: box, token: () => 't'),
      now: () => DateTime.utc(2026, 11, 11, 1),
    );
    await show(tester);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('trống và màn 320 điểm chữ 1,5 không tràn', (tester) async {
    await show(tester, size: const Size(320, 568), scale: 1.5);
    expect(find.textContaining('Không còn đơn chờ liên hệ'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    await show(tester, size: const Size(320, 568), scale: 1.5, pending: false);
    await tester.scrollUntilVisible(
      find.text('Hôm nay chưa có đơn giao'),
      100,
      scrollable: find.descendant(of: find.byType(TodayView), matching: find.byType(Scrollable)).first,
    );
    expect(find.text('Hôm nay chưa có đơn giao'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('thẻ có nút không tràn ở màn 320 điểm chữ 1,5', (tester) async {
    api.items = [order('1', '2026-11-12', failed: 1)];
    await show(tester, size: const Size(320, 568), scale: 1.5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('mỗi lần tải đơn thì đặt lại nhắc trễ theo ngưỡng của công ty', (tester) async {
    final scheduler = FakeScheduler();
    controller.reminders = LateReminders(scheduler, now: () => DateTime.utc(2026, 11, 11));
    api.agreed.add('9');
    api.items = [order('1', '2026-11-12', time: '10:00'), order('9', '2026-11-12', status: 'CONTACTED')];
    await show(tester);
    expect(scheduler.scheduled, hasLength(2));
    expect(scheduler.scheduled[reminderId('1')]!.title, 'Còn 45 phút tới giờ hẹn đơn DH1');
  });

  testWidgets('đơn đang chạy bị quản lý lấy lại thì báo nhân viên ngay trên màn hình', (tester) async {
    final runBox = await tester.runAsync(() => Hive.openBox<dynamic>('delivery_runs', bytes: Uint8List(0)));
    final runs = RunController(
      repository: RunRepository(runBox!),
      queue: RunQueue(api: RecordingApi(), box: runBox, token: () => 't'),
      tracker: FakeTracker(),
      camera: FakeCamera(),
    );
    api.items = [order('1', '2026-11-12', status: 'CONTACTED')];
    await show(tester, runs: runs);
    await tester.runAsync(() async {
      await runs.start(CourierOrder.fromJson(api.items.first));
      await runs.reconcile([]);
    });
    await tester.pumpAndSettle();
    expect(find.text('Đơn DH1 đã bị quản lý lấy lại hoặc hủy; app đã dừng ghi quãng đường.'), findsOneWidget);
  });

  testWidgets('màn Giao Hàng tính lại số Trễ mỗi đầu phút mà không cần tải lại', (tester) async {
    var now = DateTime.utc(2026, 11, 11, 2, 9, 30); // 09:09:30 giờ Việt Nam
    controller = AssignedOrdersController(CourierOrdersRepository(api: api, box: box, token: () => 't'), now: () => now);
    api.agreed.add('4');
    api.items = [order('4', '2026-11-11', status: 'CONTACTED', time: '09:10')];
    await show(tester, pending: false);
    expect(stat('stat-late', '0'), findsOneWidget);
    final loads = api.loads;
    now = DateTime.utc(2026, 11, 11, 2, 10, 1);
    await tester.pump(const Duration(minutes: 1));
    expect(stat('stat-late', '1'), findsOneWidget);
    expect(api.loads, loads);
  });

  testWidgets('tab Chờ liên hệ có ô Tuyến ngày mai: chốt tuyến, mở Xem tuyến', (tester) async {
    api.agreed.addAll(['8', '9']);
    api.items = [
      order('8', '2026-11-12', status: 'CONTACTED'),
      order('9', '2026-11-12', status: 'CONTACTED'),
      order('1', '2026-11-12'),
    ];
    await show(tester, size: const Size(390, 1600));
    expect(find.descendant(of: find.byKey(const Key('upcoming-tomorrow')), matching: find.text('2 đơn đã liên hệ · Chưa chốt')),
        findsOneWidget);
    await tester.tap(find.byKey(const Key('route-confirm')));
    await tester.pumpAndSettle();
    expect(api.confirmed, ['8', '9']);
    expect(find.textContaining('✓ Đã chốt'), findsOneWidget);
    await tester.tap(find.byKey(const Key('route-open-2026-11-12')));
    await tester.pumpAndSettle();
    expect(find.text('Tuyến ngày 12/11'), findsOneWidget);
    expect(find.byKey(const Key('delivery-card-8')), findsOneWidget);
  });

  group('kéo xuống để làm mới, tự tải lại', () {
    Future<void> pull(WidgetTester tester, Type list) async {
      final scrollable = find.descendant(of: find.byType(list), matching: find.byType(Scrollable)).first;
      await tester.fling(scrollable, const Offset(0, 500), 1500);
      await tester.pumpAndSettle();
    }

    testWidgets('không còn nút làm mới; kéo xuống ở cả hai tab (kể cả khi trống) thì tải lại', (tester) async {
      api.items = [order('1', '2026-11-12')];
      await show(tester, pending: false);
      expect(find.byTooltip('Làm mới đơn'), findsNothing);
      var loads = api.loads;
      await pull(tester, TodayView);
      expect(api.loads, greaterThan(loads));
      await tester.tap(find.byKey(const Key('tab-pending')));
      await tester.pumpAndSettle();
      loads = api.loads;
      await pull(tester, ListView);
      expect(api.loads, greaterThan(loads));
    });

    testWidgets('mất mạng mà kéo để làm mới thì báo chưa có mạng, giữ bản lưu', (tester) async {
      api.items = [order('1', '2026-11-12')];
      await show(tester, pending: false);
      api.offline = true;
      await pull(tester, TodayView);
      expect(find.textContaining('Chưa có mạng'), findsOneWidget);
      // Dòng báo bản lưu dưới tiêu đề vẫn còn (cùng chữ với thông báo nổi).
      expect(find.textContaining('Đang xem dữ liệu lúc'), findsNWidgets(2));
    });

    testWidgets('màn đang mở thì tự tải lại sau 2 phút; mất mạng thì thử lại sau 10 giây', (tester) async {
      api.items = [order('1', '2026-11-12')];
      await show(tester, pending: false);
      var loads = api.loads;
      await tester.pump(const Duration(minutes: 2));
      await tester.pumpAndSettle();
      expect(api.loads, greaterThan(loads));
      api.offline = true;
      await tester.pump(const Duration(minutes: 2));
      await tester.pumpAndSettle();
      loads = api.loads;
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(api.loads, greaterThan(loads));
    });
  });

  testWidgets('tab Đang giao không còn thanh Xem cả tuyến · Chốt tuyến dưới đáy', (tester) async {
    api.agreed.add('4');
    api.items = [order('4', '2026-11-11', status: 'CONTACTED')];
    await show(tester, pending: false);
    expect(find.byKey(const Key('route-whole')), findsNothing);
    expect(find.byKey(const Key('route-confirm')), findsNothing);
    expect(find.byKey(const Key('whole-route')), findsOneWidget);
  });

  testWidgets('vừa tải sẵn lúc đăng nhập thì mở màn không tải lại lần nữa (specs/010 R1)', (tester) async {
    api.items = [order('1', '2026-11-11', status: 'CONTACTED')];
    await controller.refresh();
    final before = api.loads;
    await show(tester, pending: false);
    expect(api.loads, before);
    expect(find.byKey(const Key('delivery-card-1')), findsOneWidget);
  });

  testWidgets('chưa tải lần nào thì mở màn tải như cũ', (tester) async {
    api.items = [order('1', '2026-11-11', status: 'CONTACTED')];
    await show(tester, pending: false);
    expect(api.loads, greaterThan(0));
    expect(find.byKey(const Key('delivery-card-1')), findsOneWidget);
  });

  group('vuốt mượt (specs/010 US2)', () {
    testWidgets('tab Chờ liên hệ chỉ dựng các thẻ gần màn hình', (tester) async {
      api.items = [for (var i = 1; i <= 30; i++) order('$i', '2026-11-12', time: '${(i % 12 + 8).toString().padLeft(2, '0')}:00')];
      await show(tester);
      expect(find.text('Chờ liên hệ (30)'), findsOneWidget);
      expect(find.byType(AssignedOrderCard, skipOffstage: false).evaluate().length, lessThan(30));
    });

    testWidgets('đang vuốt thì hoãn tự tải lại, ngừng vuốt thì tải ngay', (tester) async {
      api.items = [for (var i = 1; i <= 30; i++) order('$i', '2026-11-12')];
      await show(tester);
      final before = api.loads;
      final gesture = await tester.startGesture(tester.getCenter(find.byType(Scrollable).first));
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.moveBy(const Offset(0, -40));
      await tester.pump(const Duration(minutes: 2, seconds: 5));
      expect(api.loads, before, reason: 'đang giữ tay vuốt thì không tải');
      await gesture.up();
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(api.loads, greaterThan(before));
    });
  });
}
