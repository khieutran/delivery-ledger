import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/shift/data/shift_repository.dart';
import 'package:so_giao_hang/features/shift/presentation/controllers/shift_controller.dart';
import 'package:so_giao_hang/features/shift/presentation/screens/shift_screen.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class ShiftApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = false;
  int openCount = 0;
  int closes = 0;
  List<Map<String, dynamic>> orders = [
    {'id': 'a', 'code': 'DH000001', 'customerName': 'chị Mai', 'method': 'CASH', 'cashVnd': 1000000, 'wageVnd': 120000},
    {'id': 'b', 'code': 'DH000002', 'customerName': 'anh Nam', 'method': 'TRANSFER', 'cashVnd': 0, 'wageVnd': 117000},
    {'id': 'c', 'code': 'DH000003', 'customerName': 'cô Lan', 'method': 'CASH', 'cashVnd': 800000, 'wageVnd': 100000},
  ];
  final history = <Map<String, dynamic>>[];

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (offline) throw const ConnectionException();
    final cash = orders.fold<int>(0, (sum, order) => sum + (order['cashVnd'] as int));
    final wage = orders.fold<int>(0, (sum, order) => sum + (order['wageVnd'] as int));
    if (method == 'GET' && path == '/me/shift') {
      return {'orders': orders, 'cashVnd': cash, 'wageVnd': wage, 'dueVnd': cash - wage, 'openCount': openCount};
    }
    if (method == 'GET' && path == '/me/shifts') return {'items': history};
    if (method == 'POST' && path == '/me/shifts') {
      closes++;
      final shift = {
        'id': (body! as Map)['id'],
        'closedAt': '2026-11-11T12:00:00.000Z',
        'orderCount': orders.length,
        'cashVnd': cash,
        'wageVnd': wage,
        'dueVnd': cash - wage,
        'reconciled': false,
      };
      history.insert(0, shift);
      orders = [];
      return shift;
    }
    throw StateError('$method $path');
  }
}

void main() {
  late ShiftApi api;
  var pendingCompletions = <String>[];
  var openOnDevice = 0;

  Future<ShiftController> show(WidgetTester tester, {Size size = const Size(390, 900), double scale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = ShiftController(
      repository: ShiftRepository(api: api, token: () => 't'),
      pendingCompletions: () => pendingCompletions,
      openOrders: () => openOnDevice,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: ShiftScreen(controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  setUp(() {
    api = ShiftApi();
    pendingCompletions = [];
    openOnDevice = 0;
  });

  String text(WidgetTester tester, String key) => tester
      .widgetList<Text>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)))
      .map((widget) => widget.data)
      .join(' ');

  testWidgets('danh sách đơn chưa chốt và ba số máy chủ tính', (tester) async {
    await show(tester);
    expect(find.text('DH000001 · chị Mai'), findsOneWidget);
    expect(text(tester, 'shift-cash'), contains('1.800.000đ'));
    expect(text(tester, 'shift-wage'), contains('337.000đ'));
    expect(text(tester, 'shift-due'), contains('Tiền phải nộp'));
    expect(text(tester, 'shift-due'), contains('1.463.000đ'));
    expect(find.textContaining('tip'), findsNothing);
  });

  testWidgets('tiền mặt ít hơn công thì ghi Công ty trả bạn', (tester) async {
    api.orders = [api.orders[1]];
    await show(tester);
    expect(text(tester, 'shift-due'), contains('Công ty trả bạn'));
    expect(text(tester, 'shift-due'), contains('117.000đ'));
  });

  testWidgets('nút Chốt ca tắt kèm lý do: còn đơn đang giao, còn bản chưa gửi, chưa có đơn', (tester) async {
    openOnDevice = 2;
    await show(tester);
    expect(tester.widget<FilledButton>(find.byKey(const Key('shift-close'))).onPressed, isNull);
    expect(find.text('Còn 2 đơn đang giao, hoàn thành hết mới chốt được ca'), findsOneWidget);

    openOnDevice = 0;
    pendingCompletions = ['DH000009'];
    await tester.pumpWidget(const SizedBox());
    await show(tester);
    expect(find.text('Còn 1 đơn chưa gửi, cần có mạng để chốt ca'), findsOneWidget);
    expect(find.text('DH000009 · Chưa gửi, công tính sau khi gửi'), findsOneWidget);
    expect(text(tester, 'shift-wage'), contains('337.000đ'), reason: 'đơn chưa gửi không cộng vào tổng');

    pendingCompletions = [];
    api.orders = [];
    await tester.pumpWidget(const SizedBox());
    await show(tester);
    expect(find.text('Chưa có đơn hoàn thành'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('shift-close'))).onPressed, isNull);
  });

  testWidgets('chốt ca: hỏi lại, hiện kết quả, ca vào lịch sử với nhãn Chờ đối soát', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('shift-close')));
    await tester.pumpAndSettle();
    expect(find.text('Chốt ca với 3 đơn?'), findsOneWidget);
    await tester.tap(find.text('Chốt ca').last);
    await tester.pumpAndSettle();
    expect(api.closes, 1);
    expect(find.text('Đã chốt ca: phải nộp 1.463.000đ'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Chờ đối soát'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Chờ đối soát'), findsOneWidget);
  });

  testWidgets('máy chủ báo còn đơn đang giao (tab trên máy chưa cập nhật) thì cũng tắt nút', (tester) async {
    api.openCount = 1;
    await show(tester);
    expect(tester.widget<FilledButton>(find.byKey(const Key('shift-close'))).onPressed, isNull);
    expect(find.text('Còn 1 đơn đang giao, hoàn thành hết mới chốt được ca'), findsOneWidget);
  });

  testWidgets('màn 320 điểm chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(320, 640), scale: 1.5);
    expect(tester.takeException(), isNull);
  });
}
