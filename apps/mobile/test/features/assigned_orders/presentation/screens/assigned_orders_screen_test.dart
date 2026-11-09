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
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: AssignedOrdersScreen(
            controller: controller,
            initialDate: date,
            runs: runs,
            today: () => DateTime(2026, 11, 11),
            launch: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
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
    // Ô đếm: 3 đã chia, 1 đã liên hệ, 1 chưa gọi được.
    for (final (key, value) in [('stat-assigned', '3'), ('stat-contacted', '1'), ('stat-not-reached', '1')]) {
      expect(find.descendant(of: find.byKey(Key(key)), matching: find.text(value)), findsOneWidget);
    }
  });

  testWidgets('Đơn lên tuyến mặc định ngày mai, chỉ có đơn đã đồng ý', (tester) async {
    api.agreed.add('9');
    api.items = [order('1', '2026-11-12'), order('9', '2026-11-12', status: 'CONTACTED'), order('3', '2026-11-14')];
    await show(tester);
    expect(find.text('Đơn lên tuyến (1)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('segment-day')));
    await tester.pumpAndSettle();
    expect(find.textContaining('12/11/2026'), findsWidgets);
    expect(find.text('Khách 9'), findsOneWidget);
    expect(find.text('Khách 1'), findsNothing);
    expect(find.text('Khách 3'), findsNothing);
    // Chặng đầu từ công ty, có Chốt tuyến.
    expect(find.text('Từ Công ty Mẫu'), findsOneWidget);
    expect(find.byKey(const Key('route-confirm')), findsOneWidget);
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
    expect(find.text('Đơn lên tuyến (1)'), findsOneWidget);
    expect(find.textContaining('DH1 đã lên tuyến'), findsOneWidget);
    await tester.tap(find.byKey(const Key('card-directions-2')));
    expect(opened.last.queryParameters['origin'], '1 Lê Lợi, Thủ Đức, TP. Hồ Chí Minh');
    // Đơn ngày khác vẫn đi từ công ty.
    await tester.tap(find.byKey(const Key('card-directions-3')));
    expect(opened.last.queryParameters['origin'], '1 Nguyễn Huệ');

    await tester.tap(find.byKey(const Key('segment-day')));
    await tester.pumpAndSettle();
    expect(find.text('Khách 1'), findsOneWidget);
    expect(find.text('Từ Công ty Mẫu'), findsOneWidget);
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
    await tester.tap(find.byKey(const Key('segment-day')));
    await tester.pumpAndSettle();
    expect(find.text('Khách 1'), findsOneWidget);
    expect(find.text('Chưa đồng bộ'), findsOneWidget);
    controller.queue!.dispose();
  });

  testWidgets('mở từ thông báo một ngày thì vào mục Đơn lên tuyến của ngày đó', (tester) async {
    api.agreed.addAll(['3', '1']);
    api.items = [order('3', '2026-11-14', status: 'CONTACTED'), order('1', '2026-11-12', status: 'CONTACTED')];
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
}
