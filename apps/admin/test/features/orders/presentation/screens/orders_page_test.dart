import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/screens/orders_page.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/widgets/order_labels.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'package:so_giao_hang_admin/features/orders/data/assignment_repository.dart';
import 'package:so_giao_hang_admin/features/orders/data/order_models.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/controllers/orders_controller.dart';

import '../../../../support/fake_orders.dart';

void main() {
  late FakeOrders orders;
  late FakeAssignment assignment;

  Future<void> show(WidgetTester tester, {Size size = const Size(1280, 900), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: OrdersPage(
                repository: orders,
                assignment: assignment,
                onImport: () {},
                onCreate: () {},
                onOpen: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    orders = FakeOrders();
    assignment = FakeAssignment();
  });

  testWidgets('hiện từng đơn với mã, khách, quận, ngày giờ, giá và trạng thái', (tester) async {
    await show(tester);
    expect(find.text('DH000001'), findsOneWidget);
    expect(find.text('chị Lan'), findsOneWidget);
    expect(find.text('08/11/2026 09:00'), findsWidgets);
    expect(find.text('1.990.000đ'), findsOneWidget);
    expect(find.widgetWithText(OrderStatusChip, 'Hủy'), findsOneWidget);
    expect(find.widgetWithText(OrderStatusChip, 'Mới'), findsNWidgets(2));
    expect(find.text('3 đơn'), findsOneWidget);
  });

  testWidgets('menu Quận có số đơn, tick thì lọc theo quận và nút ghi tên quận', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('filter-district')));
    await tester.pumpAndSettle();
    expect(find.text('Thủ Đức 2'), findsOneWidget);
    await tester.tap(find.text('Thủ Đức 2'));
    await tester.pumpAndSettle();
    expect(orders.filters.last.districts, {'Thủ Đức'});
    await tester.tapAt(const Offset(5, 890));
    await tester.pumpAndSettle();
    expect(find.text('chị Lan'), findsNothing);
    expect(find.text('anh Minh'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('filter-district')), matching: find.text('Thủ Đức')), findsOneWidget);
  });

  Future<void> pick(WidgetTester tester, String menu, String item) async {
    await tester.tap(find.byKey(Key(menu)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key(item)));
    await tester.pumpAndSettle();
  }

  testWidgets('lọc trạng thái và tìm kiếm gửi đúng bộ lọc', (tester) async {
    await show(tester);
    await pick(tester, 'filter-status', 'status-CANCELLED');
    expect(orders.filters.last.status, 'CANCELLED');
    expect(find.descendant(of: find.byKey(const Key('filter-status')), matching: find.text('Đã hủy')), findsOneWidget);
    // Có lọc khác mặc định thì hiện Xóa lọc; bấm thì về đơn hôm nay, mọi trạng thái.
    await tester.tap(find.byKey(const Key('filters-reset')));
    await tester.pumpAndSettle();
    expect(orders.filters.last.status, isNull);
    expect(orders.filters.last.from, isNotNull);
    expect(find.byKey(const Key('filters-reset')), findsNothing);
    await tester.enterText(find.byKey(const Key('orders-search')), 'DH000002');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(orders.filters.last.query, 'DH000002');
  });

  testWidgets('chọn nhiều đơn thấy số đơn và tổng giá', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('select-o1')));
    await tester.tap(find.byKey(const Key('select-o2')));
    await tester.pump();
    expect(find.text('Đã chọn 2 đơn'), findsOneWidget);
    expect(find.text('Tổng 2.989.000đ'), findsOneWidget);
    await tester.tap(find.byKey(const Key('select-all')));
    await tester.pump();
    expect(find.text('Đã chọn 3 đơn'), findsOneWidget);
  });

  testWidgets('bấm Bỏ chọn thì thanh đơn đang chọn biến mất', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('select-o1')));
    await tester.pump();
    expect(find.byKey(const Key('selection-bar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('clear-selection')));
    await tester.pump();
    expect(find.byKey(const Key('selection-bar')), findsNothing);
    final box = tester.widget<Checkbox>(find.byKey(const Key('select-o1')));
    expect(box.value, isFalse);
  });

  testWidgets('dưới ngày cúng có ngày âm lịch', (tester) async {
    await show(tester);
    expect(find.text('30/9 âm'), findsWidgets);
  });

  List<OrderSummary> many(int count) => [
    for (var i = 1; i <= count; i++)
      sampleOrder(id: 'm$i', code: 'DH${i.toString().padLeft(6, '0')}', name: 'khách $i'),
  ];

  testWidgets('tiêu đề và nút một hàng; tìm kiếm và các menu lọc gọn trên một hàng bên dưới', (tester) async {
    await show(tester, size: const Size(1600, 900));
    final title = tester.getCenter(find.text('Đơn hàng')).dy;
    final create = tester.getCenter(find.byKey(const Key('open-create'))).dy;
    expect((create - title).abs(), lessThan(16));
    final search = tester.getCenter(find.byKey(const Key('orders-search'))).dy;
    expect(search, greaterThan(title));
    for (final key in ['filter-date', 'filter-status', 'assignee-filter', 'filter-district', 'filter-sort']) {
      expect((tester.getCenter(find.byKey(Key(key))).dy - search).abs(), lessThan(12), reason: key);
    }
    expect(find.descendant(of: find.byKey(const Key('filter-date')), matching: find.text('Hôm nay')), findsOneWidget);
    expect(find.byKey(const Key('filters-reset')), findsNothing);
  });

  testWidgets('menu ngày: mọi ngày, ngày mai, hôm nay', (tester) async {
    await show(tester);
    await pick(tester, 'filter-date', 'date-all');
    expect(orders.filters.last.from, isNull);
    expect(find.descendant(of: find.byKey(const Key('filter-date')), matching: find.text('Mọi ngày')), findsOneWidget);
    await pick(tester, 'filter-date', 'date-tomorrow');
    final now = DateTime.now();
    expect(orders.filters.last.from, DateTime(now.year, now.month, now.day + 1));
    expect(find.descendant(of: find.byKey(const Key('filter-date')), matching: find.text('Ngày mai')), findsOneWidget);
    await pick(tester, 'filter-date', 'date-today');
    expect(orders.filters.last.from, DateTime(now.year, now.month, now.day));
  });

  testWidgets('mỗi trang 20 đơn, bấm trang sau thấy phần còn lại', (tester) async {
    orders.orders = many(25);
    await show(tester);
    expect(find.text('25 đơn'), findsOneWidget);
    expect(find.text('Trang 1/2'), findsOneWidget);
    expect(find.text('DH000001'), findsOneWidget);
    expect(find.text('DH000021', skipOffstage: false), findsNothing);
    await tester.tap(find.byKey(const Key('page-next')));
    await tester.pumpAndSettle();
    expect(find.text('Trang 2/2'), findsOneWidget);
    expect(find.text('DH000021'), findsOneWidget);
    expect(find.text('DH000001', skipOffstage: false), findsNothing);
    await tester.tap(find.byKey(const Key('page-prev')));
    await tester.pumpAndSettle();
    expect(find.text('Trang 1/2'), findsOneWidget);
  });

  testWidgets('đơn đã chọn vẫn giữ khi chuyển trang', (tester) async {
    orders.orders = many(25);
    await show(tester);
    await tester.tap(find.byKey(const Key('select-m1')));
    await tester.tap(find.byKey(const Key('page-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('select-m21')));
    await tester.pump();
    expect(find.text('Đã chọn 2 đơn'), findsOneWidget);
  });

  testWidgets('trang không cuộn, chỉ danh sách trong bảng cuộn', (tester) async {
    orders.orders = many(20);
    await show(tester);
    final before = tester.getTopLeft(find.byKey(const Key('orders-search')));
    await tester.drag(find.byKey(const Key('orders-scroll')), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(const Key('orders-search'))), before);
    expect(find.byKey(const Key('page-next')), findsOneWidget);
    expect(find.text('DH000020'), findsOneWidget);
  });

  testWidgets('sang trang mới thì danh sách cuộn lại từ đầu', (tester) async {
    orders.orders = many(40);
    await show(tester);
    await tester.drag(find.byKey(const Key('orders-scroll')), const Offset(0, -3000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('page-next')));
    await tester.pumpAndSettle();
    expect(find.text('DH000021'), findsOneWidget);
  });

  testWidgets('không có đơn thì có trạng thái trống', (tester) async {
    orders.orders = [];
    await show(tester);
    expect(find.text('Chưa có đơn nào'), findsOneWidget);
  });

  testWidgets('tải lỗi thì báo và thử lại được', (tester) async {
    orders.failure = const ApiException('NETWORK', 'Mất mạng', 0);
    await show(tester);
    expect(find.text('Mất mạng'), findsOneWidget);
    orders.failure = null;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('chị Lan'), findsOneWidget);
  });

  testWidgets('màn hẹp và chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(390, 844), textScale: 1.5);
    expect(tester.takeException(), isNull);
    expect(find.text('chị Lan'), findsOneWidget);
  });

  group('chia đơn', () {
    testWidgets('thanh đơn đang chọn có nút Chia cho nhân viên; chia xong bỏ chọn và tải lại', (tester) async {
      await show(tester);
      await tester.tap(find.byKey(const Key('select-o1')));
      await tester.tap(find.byKey(const Key('select-o2')));
      await tester.pump();
      final loads = orders.filters.length;

      await tester.tap(find.byKey(const Key('assign-selected')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lê Thị Lan'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('assign-confirm')));
      await tester.pumpAndSettle();

      expect(assignment.assigned.single.ids, ['o1', 'o2']);
      expect(assignment.assigned.single.to, 'c1');
      expect(find.byKey(const Key('selection-bar')), findsNothing);
      expect(orders.filters.length, greaterThan(loads));
      expect(find.text('Đã chia 2 đơn'), findsOneWidget);
    });

    testWidgets('báo số đơn bị bỏ qua vì đã hủy', (tester) async {
      assignment.nextResult = const AssignResult(
        assigned: ['o1'],
        unchanged: [],
        skipped: [(id: 'o3', reason: 'CANCELLED')],
      );
      await show(tester);
      await tester.tap(find.byKey(const Key('select-all')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('assign-selected')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lê Thị Lan'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('assign-confirm')));
      await tester.pumpAndSettle();
      expect(find.text('Đã chia 1 đơn, bỏ qua 1 đơn đã hủy'), findsOneWidget);
    });

    testWidgets('Bỏ chia chỉ gửi các đơn đang có người giữ', (tester) async {
      orders.orders = [
        sampleOrder(
          id: 'h1',
          status: 'ASSIGNED',
          assignee: const OrderPerson(id: 'c1', fullName: 'Lê Thị Lan'),
        ),
        sampleOrder(id: 'n1', code: 'DH000002', name: 'anh Minh'),
      ];
      await show(tester);
      await tester.tap(find.byKey(const Key('select-all')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('unassign-selected')));
      await tester.pumpAndSettle();
      expect(assignment.unassigned.single, ['h1']);
      expect(find.text('Đã bỏ chia 1 đơn'), findsOneWidget);
    });

    testWidgets('không có đơn nào đang có người giữ thì không bấm được Bỏ chia', (tester) async {
      await show(tester);
      await tester.tap(find.byKey(const Key('select-o1')));
      await tester.pump();
      final button = tester.widget<OutlinedButton>(find.byKey(const Key('unassign-selected')));
      expect(button.onPressed, isNull);
    });
  });

  group('theo dõi liên hệ', () {
    testWidgets('dấu trạng thái có chữ, cột nhân viên có tên và số lần chưa gọi được', (tester) async {
      orders.orders = [
        sampleOrder(id: 'n1'),
        sampleOrder(
          id: 'a1',
          code: 'DH000002',
          name: 'anh Minh',
          status: 'ASSIGNED',
          assignee: const OrderPerson(id: 'c1', fullName: 'Lê Thị Lan'),
          failedContactCount: 2,
        ),
        sampleOrder(
          id: 'k1',
          code: 'DH000003',
          name: 'chị Hồng',
          status: 'CONTACTED',
          assignee: const OrderPerson(id: 'c2', fullName: 'Trần Văn Minh'),
        ),
      ];
      await show(tester);
      expect(find.widgetWithText(OrderStatusChip, 'Mới'), findsOneWidget);
      expect(find.widgetWithText(OrderStatusChip, 'Chia'), findsOneWidget);
      expect(find.widgetWithText(OrderStatusChip, 'Gọi'), findsOneWidget);
      expect(find.text('Lê Thị Lan'), findsOneWidget);
      expect(find.text('Chưa gọi được 2'), findsOneWidget);
      expect(find.text('Chưa chia'), findsWidgets);
    });

    testWidgets('lọc theo trạng thái mới và theo nhân viên hoặc chưa chia', (tester) async {
      await show(tester);
      await pick(tester, 'filter-status', 'status-ASSIGNED');
      expect(orders.filters.last.status, 'ASSIGNED');

      await pick(tester, 'assignee-filter', 'assignee-none');
      expect(orders.filters.last.assignee, 'none');

      await pick(tester, 'assignee-filter', 'assignee-c2');
      expect(orders.filters.last.assignee, 'c2');
      expect(find.descendant(of: find.byKey(const Key('assignee-filter')), matching: find.text('Trần Văn Minh')), findsOneWidget);
      expect(orders.filters.last.toQueryString(), contains('assignee=c2'));
    });
  });

  group('đơn bị trả về', () {
    testWidgets('có dấu Bị trả về kèm người trả và lý do', (tester) async {
      orders.orders = [
        sampleOrder(
          id: 'r1',
          returned: OrderReturn(
            by: const OrderPerson(id: 'c1', fullName: 'Lê Thị Lan'),
            at: DateTime.utc(2026, 11, 9, 3),
            reason: 'Trùng giờ đơn chị Lan',
          ),
        ),
      ];
      await show(tester);
      expect(find.text('Bị trả về'), findsOneWidget);
      expect(find.textContaining('Lê Thị Lan: Trùng giờ đơn chị Lan'), findsOneWidget);
    });

    testWidgets('lọc Bị trả về gửi đúng bộ lọc', (tester) async {
      await show(tester);
      await pick(tester, 'assignee-filter', 'assignee-returned');
      expect(orders.filters.last.returned, isTrue);
      expect(orders.filters.last.assignee, isNull);
      expect(orders.filters.last.toQueryString(), contains('returned=true'));
    });
  });

  testWidgets('lọc Đang tới, Đã tới và Trễ', (tester) async {
    await show(tester);
    for (final status in ['ON_THE_WAY', 'ARRIVED', 'COMPLETED', 'LATE']) {
      await pick(tester, 'filter-status', 'status-$status');
      expect(orders.filters.last.status, status);
    }
    expect(orders.filters.last.toQueryString(), endsWith('&late=1'));
    expect(const OrderFilter(status: 'ARRIVED').toQueryString(), '?status=ARRIVED');
  });

  testWidgets('dấu Đang tới, Đã tới và nhãn Sắp trễ, Trễ, Tới trễ N phút trên dòng đơn', (tester) async {
    const courier = OrderPerson(id: 'c1', fullName: 'Lê Thị Lan');
    orders.orders = [
      sampleOrder(id: 'w1', name: 'đang tới', status: 'ON_THE_WAY', assignee: courier, late: 'SOON'),
      sampleOrder(id: 'w2', code: 'DH000002', name: 'trễ', status: 'CONTACTED', assignee: courier, late: 'LATE'),
      sampleOrder(id: 'w3', code: 'DH000003', name: 'tới trễ', status: 'ARRIVED', assignee: courier, arrivedLateMinutes: 12),
    ];
    await show(tester);
    expect(find.widgetWithText(OrderStatusChip, 'Đi'), findsOneWidget);
    expect(find.widgetWithText(OrderStatusChip, 'Tới'), findsOneWidget);
    expect(find.widgetWithText(LateTag, 'Sắp trễ'), findsOneWidget);
    expect(find.widgetWithText(LateTag, 'Trễ'), findsOneWidget);
    expect(find.widgetWithText(LateTag, 'Tới trễ 12 phút'), findsOneWidget);
  });

  test('mặc định lọc đơn giao hôm nay; bỏ lọc ngày thì xem mọi ngày', () async {
    final controller = OrdersController(orders, today: () => DateTime(2026, 11, 12, 15, 30));
    expect(controller.filter.from, DateTime(2026, 11, 12));
    expect(controller.filter.to, DateTime(2026, 11, 12));
    expect(controller.filter.toQueryString(), '?from=2026-11-12&to=2026-11-12');
    await controller.setDates(null, null);
    expect(orders.filters.last.from, isNull);
    controller.dispose();
  });

  test('đọc dòng đơn hoàn thành như máy chủ trả trong danh sách (không có ảnh)', () {
    final order = OrderSummary.fromJson({
      'id': 'o1',
      'code': 'DH000001',
      'customerName': 'chị Lan',
      'phones': ['0900000101'],
      'district': 'Quận 1',
      'address': '12 Đường Mẫu',
      'ceremonyDate': '2026-11-12',
      'ceremonyTime': '09:00',
      'packageName': 'Gói 2',
      'priceVnd': 1990000,
      'depositVnd': 0,
      'status': 'COMPLETED',
      'completion': {
        'completedAt': '2026-11-12T03:00:00.000Z',
        'method': 'CASH',
        'cashVnd': 1990000,
        'transferVnd': 0,
        'note': '',
      },
      'wageVnd': 120000,
      'shiftId': null,
      'reconciliationNumber': 3,
    });
    expect(order.completion!.method, 'CASH');
    expect(order.completion!.photos, isEmpty);
    expect(order.reconciliationNumber, 3);
  });

  test('đọc trạng thái trễ và lượt chạy từ máy chủ', () {
    final order = OrderSummary.fromJson({
      'id': 'o1',
      'code': 'DH000001',
      'customerName': 'chị Lan',
      'phones': ['0900000101'],
      'district': 'Quận 1',
      'address': '12 Đường Mẫu',
      'ceremonyDate': '2026-11-12',
      'ceremonyTime': '09:00',
      'packageName': 'Gói 2',
      'priceVnd': 1990000,
      'depositVnd': 0,
      'status': 'ARRIVED',
      'late': null,
      'arrivedLateMinutes': 12,
      'run': {
        'id': 'r1',
        'startedAt': '2026-11-12T01:30:00.000Z',
        'arrivedAt': '2026-11-12T02:12:00.000Z',
        'gpsMeters': 3400,
        'editedMeters': 3600,
        'editReason': '',
        'gpsState': 'OK',
        'hasPhoto': true,
        'photoTakenAt': '2026-11-12T02:12:00.000Z',
        'photoLat': 10.77,
        'photoLng': 106.7,
      },
    });
    expect(order.arrivedLateMinutes, 12);
    expect(order.run!.meters, 3600);
    expect(order.run!.gpsMeters, 3400);
    expect(order.run!.hasPhoto, isTrue);
    expect(order.run!.photoLat, 10.77);
  });
}
