import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/contact_queue.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/photo_taker.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_queue.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/run_controller.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/screens/assigned_order_detail_screen.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_cache.dart';
import 'package:so_giao_hang/features/catalog/data/catalog_repository.dart';
import 'package:so_giao_hang/features/catalog/presentation/controllers/catalog_controller.dart';
import 'package:so_giao_hang/features/catalog/presentation/screens/package_screen.dart';
import 'package:so_giao_hang/features/catalog/presentation/screens/template_screen.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../support/run_fakes.dart';
import '../../../catalog/data/catalog_models_test.dart' show templateJson;
import '../../../catalog/data/catalog_repository_test.dart' show CatalogApi;
import '../../data/courier_order_test.dart' show orderJson;

class DetailApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = true;
  final posts = <Map<String, dynamic>>[];
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (offline) throw const ConnectionException();
    posts.add(Map<String, dynamic>.from(body! as Map));
    return {'id': 'contact-1'};
  }
}

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late DetailApi api;
  late ContactQueue queue;
  late CourierOrder order;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('detail_widget_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('pending_contacts', bytes: Uint8List(0));
    api = DetailApi();
    queue = ContactQueue(api: api, box: box, token: () => 't');
    order = CourierOrder.fromJson({
      'id': 'a',
      'code': 'A',
      'status': 'ASSIGNED',
      'customerName': 'Khách Giả',
      'phones': ['0900000001', '0900000002'],
      'district': 'Quận 1',
      'address': 'Đường Giả',
      'ceremonyDate': '2026-11-12',
      'ceremonyTime': '09:00',
      'packageName': 'Gói A',
      'templateName': 'Mẫu A',
      'items': [
        {'name': 'Hoa', 'unit': 'bó', 'quantity': 2, 'note': ''},
      ],
      'depositVnd': 200000,
      'gifts': 'Nhang',
      'note': 'Đến sớm',
      'failedContactCount': 1,
      'contacts': [
        {
          'id': 'c',
          'result': 'NOT_REACHED',
          'phone': '0900000001',
          'note': 'Máy bận',
          'recordedAt': '2026-11-08T02:00:00Z',
        },
      ],
    });
  });
  tearDown(() async {
    queue.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  testWidgets('chi tiết đủ dữ liệu, không có giá bán, có lịch sử và nhãn chờ', (tester) async {
    await queue.record(orderId: 'a', result: 'NOT_REACHED', phone: '0900000001');
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: AssignedOrderDetailScreen(order: order, queue: queue),
      ),
    );
    await tester.pumpAndSettle();
    for (final value in [
      'Khách Giả',
      '0900000001',
      '0900000002',
      'Đường Giả',
      'Quận 1',
      '12/11/2026',
      '09:00',
      'Gói A',
      'Mẫu A',
      'Hoa',
      '200.000',
      'Nhang',
      'Đến sớm',
      'Máy bận',
      'Chưa đồng bộ',
    ]) {
      expect(find.textContaining(value), findsWidgets);
    }
    expect(find.textContaining('Giá bán'), findsNothing);
    // Hàng đợi hẹn giờ gửi lại khi mất mạng; dọn trước khi test kết thúc.
    queue.dispose();
  });

  Future<void> showOrder(
    WidgetTester tester,
    CourierOrder shown, {
    Size size = const Size(800, 2400),
    double scale = 1,
    CatalogController? catalog,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: AssignedOrderDetailScreen(order: shown, queue: queue, catalog: catalog),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('khung Hàng hóa: tóm tắt, nhãn thêm, đổi từ, món bớt gạch ngang (specs/013 FR-004)', (tester) async {
    await showOrder(tester, CourierOrder.fromJson(orderJson()));
    expect(find.text('Gói 1 · thêm 1, bớt 1, đổi 1'), findsOneWidget);
    expect(find.byKey(const Key('items-diff-summary')), findsOneWidget);
    expect(find.text('đổi từ 1'), findsOneWidget);
    expect(find.text('thêm'), findsOneWidget);
    final removed = find.byKey(const Key('order-item-removed-0'));
    expect(removed, findsOneWidget);
    expect(find.descendant(of: removed, matching: find.text('bớt')), findsOneWidget);
    final struck = tester.widget<Text>(find.descendant(of: removed, matching: find.text('Hoa cúng')));
    expect(struck.style?.decoration, TextDecoration.lineThrough);
    queue.dispose();
  });

  testWidgets('dòng Mẫu bày trí mở màn mẫu, kể cả mẫu đã ngưng (specs/013 US2)', (tester) async {
    final api = CatalogApi()..template = templateJson(isActive: false);
    final catalogBox = await Hive.openBox<dynamic>('catalog_cache_detail', bytes: Uint8List(0));
    final catalog = CatalogController(CatalogRepository(api: api, token: () => 't', cache: CatalogCache(catalogBox)));
    await showOrder(tester, CourierOrder.fromJson(orderJson()), catalog: catalog);
    final row = find.byKey(const Key('order-template'));
    expect(find.descendant(of: row, matching: find.text('Mẫu bày trí')), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('Cúng xe mới')), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('Xem ảnh, cách bày')), findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(TemplateScreen), findsOneWidget);
    expect(api.paths, contains('/me/templates/t1'));
    expect(find.textContaining('ngừng dùng'), findsOneWidget);
    queue.dispose();
  });

  testWidgets('đơn không gắn mẫu thì không có dòng Mẫu bày trí', (tester) async {
    final catalogBox = await Hive.openBox<dynamic>('catalog_cache_detail_none', bytes: Uint8List(0));
    final catalog = CatalogController(
      CatalogRepository(api: CatalogApi(), token: () => 't', cache: CatalogCache(catalogBox)),
    );
    await showOrder(
      tester,
      CourierOrder.fromJson({...orderJson(), 'templateId': null, 'templateName': ''}),
      catalog: catalog,
    );
    expect(find.byKey(const Key('order-template')), findsNothing);
    queue.dispose();
  });

  testWidgets('dòng Gói mở hàng chuẩn đã chụp trong đơn, kể cả gói đã ngưng (specs/013 US4)', (tester) async {
    final catalogBox = await Hive.openBox<dynamic>('catalog_cache_detail_pkg', bytes: Uint8List(0));
    // Danh mục không còn p1 (gói đã ngưng), nhưng đơn có bản chụp hàng chuẩn.
    final api = CatalogApi()
      ..catalog = {'packages': <Object>[], 'templates': <Object>[], 'company': <String, Object>{}};
    final catalog = CatalogController(CatalogRepository(api: api, token: () => 't', cache: CatalogCache(catalogBox)));
    await catalog.load();
    await showOrder(tester, CourierOrder.fromJson(orderJson()), catalog: catalog);
    final row = find.byKey(const Key('order-package'));
    expect(find.descendant(of: row, matching: find.text('Gói 1 · 1.000.000đ')), findsOneWidget);
    expect(find.descendant(of: row, matching: find.text('Hàng chuẩn')), findsOneWidget);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(PackageScreen), findsOneWidget);
    expect(find.text('Hàng chuẩn lúc tạo đơn'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('package-items')), matching: find.text('Hoa cúng')),
      findsOneWidget,
    );
    queue.dispose();
  });

  testWidgets('đơn cũ không có bản chụp: gói đang bán mở từ danh mục; gói đã ngưng không bấm được', (tester) async {
    final catalogBox = await Hive.openBox<dynamic>('catalog_cache_detail_old', bytes: Uint8List(0));
    final api = CatalogApi();
    final catalog = CatalogController(CatalogRepository(api: api, token: () => 't', cache: CatalogCache(catalogBox)));
    await catalog.load();
    final old = CourierOrder.fromJson({...orderJson(itemDiff: null), 'packageId': 'p2', 'packageName': 'Gói Xe'});
    await showOrder(tester, old, catalog: catalog);
    await tester.tap(find.byKey(const Key('order-package')));
    await tester.pumpAndSettle();
    expect(find.byType(PackageScreen), findsOneWidget);
    expect(find.text('Hàng chuẩn lúc tạo đơn'), findsNothing);
    Navigator.of(tester.element(find.byType(PackageScreen))).pop();
    await tester.pumpAndSettle();

    final retired = CourierOrder.fromJson({...orderJson(itemDiff: null), 'packageId': 'p9', 'packageName': 'Gói Cũ'});
    await showOrder(tester, retired, catalog: catalog);
    final row = find.byKey(const Key('order-package'));
    expect(find.descendant(of: row, matching: find.text('Hàng chuẩn')), findsNothing);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.byType(PackageScreen), findsNothing);
    queue.dispose();
  });

  testWidgets('đơn cũ không có so sánh: không có tóm tắt hay nhãn', (tester) async {
    await showOrder(tester, order);
    expect(find.byKey(const Key('items-diff-summary')), findsNothing);
    expect(find.text('thêm'), findsNothing);
    queue.dispose();
  });

  testWidgets('khung Hàng hóa có so sánh không tràn ở màn 320 điểm, chữ 1,5 lần', (tester) async {
    await showOrder(tester, CourierOrder.fromJson(orderJson()), size: const Size(320, 2400), scale: 1.5);
    expect(tester.takeException(), isNull);
    queue.dispose();
  });

  testWidgets('chọn số để gọi và ghi kết quả kèm ghi chú khi mất mạng', (tester) async {
    Uri? dialed;
    await tester.pumpWidget(
      MaterialApp(
        home: AssignedOrderDetailScreen(
          order: order,
          queue: queue,
          onDial: (uri) async {
            dialed = uri;
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('call-customer')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('0900000002').last);
    await tester.pumpAndSettle();
    expect(dialed.toString(), 'tel:0900000002');
    await tester.tap(find.text('Đã gọi được'));
    await tester.enterText(find.byType(TextField), 'Đã hẹn giờ');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(queue.pending.single.result, 'REACHED');
    expect(queue.pending.single.note, 'Đã hẹn giờ');
    expect(find.text('Chưa đồng bộ'), findsOneWidget);
    queue.dispose();
  });

  testWidgets('màn 320 điểm và chữ 1,5 lần không tràn', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(320, 568), textScaler: TextScaler.linear(1.5)),
          child: AssignedOrderDetailScreen(order: order, queue: queue),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('chạy đơn và thứ tự giao', () {
    late RunController runs;
    late CourierOrder contacted;
    late List<String> moved;

    setUp(() async {
      final runBox = await Hive.openBox<dynamic>('delivery_runs', bytes: Uint8List(0));
      final camera = FakeCamera()
        ..next = TakenPhoto(
          bytes: Uint8List.fromList(tinyJpeg),
          takenAt: DateTime.utc(2026, 11, 12, 2),
          lat: 10.7,
          lng: 106.7,
          accuracy: 5,
        );
      runs = RunController(
        repository: RunRepository(runBox),
        queue: RunQueue(api: RecordingApi(), box: runBox, token: () => 't'),
        tracker: FakeTracker(),
        camera: camera,
        now: () => DateTime.utc(2026, 11, 12, 1),
      );
      contacted = CourierOrder.fromJson({
        'id': 'b',
        'code': 'B',
        'status': 'CONTACTED',
        'customerName': 'Khách B',
        'phones': ['0900000003'],
        'district': 'Quận 3',
        'address': '3 Lê Lợi',
        'ceremonyDate': '2026-11-12',
        'ceremonyTime': '10:00',
      });
      moved = [];
    });
    tearDown(() => runs.queue.dispose());

    Future<void> show(WidgetTester tester, {bool first = false, bool last = false}) async {
      tester.view.physicalSize = const Size(390, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: AssignedOrderDetailScreen(
            order: contacted,
            runs: runs,
            movable: true,
            onMoveUp: first ? null : () => moved.add('up'),
            onMoveDown: last ? null : () => moved.add('down'),
          ),
        ),
      );
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();
      }
    }

    testWidgets('đơn đang chạy có Hủy xuất phát, hỏi lại rồi đơn về Đã liên hệ', (tester) async {
      await tester.runAsync(() => runs.start(contacted));
      await show(tester);
      expect(find.text('Đang giao'), findsOneWidget);
      await tester.tap(find.byKey(const Key('run-cancel-b')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('run-cancel-confirm')));
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();
      }
      expect(runs.active, isNull);
      expect(find.byKey(const Key('run-cancel-b')), findsNothing);
    });

    testWidgets('đơn đã tới có Xem ảnh và Sửa km, không có Đưa lên, Đưa xuống', (tester) async {
      await tester.runAsync(() async {
        await runs.start(contacted);
        final draft = await runs.takeArrivalPhoto();
        await runs.confirmArrive(draft!);
      });
      await show(tester);
      expect(find.text('Đã tới'), findsOneWidget); // Phase 6: Đã tới chưa phải đã giao xong
      expect(find.byKey(const Key('run-photo-b')), findsOneWidget);
      expect(find.byKey(const Key('run-edit-km-b')), findsOneWidget);
      expect(find.byKey(const Key('move-up')), findsNothing);
    });

    testWidgets('đơn chưa tới có Đưa lên trước, Đưa xuống sau; đầu hoặc cuối danh sách thì tắt nút', (tester) async {
      await show(tester);
      await tester.tap(find.byKey(const Key('move-up')));
      await tester.tap(find.byKey(const Key('move-down')));
      expect(moved, ['up', 'down']);
      await show(tester, first: true, last: true);
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('move-up'))).onPressed, isNull);
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('move-down'))).onPressed, isNull);
    });
  });
}
