import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/income/data/income_cache.dart';
import 'package:so_giao_hang/features/income/presentation/widgets/open_shift_card.dart';
import 'package:so_giao_hang/features/shift/data/shift_repository.dart';
import 'package:so_giao_hang/features/shift/presentation/controllers/shift_controller.dart';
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
  late Box<dynamic> box;
  var pendingCompletions = <String>[];
  var openOnDevice = 0;
  var closedCalls = 0;

  ShiftController controller() => ShiftController(
    repository: ShiftRepository(api: api, token: () => 't'),
    pendingCompletions: () => pendingCompletions,
    openOrders: () => openOnDevice,
    cache: IncomeCache(box, now: () => DateTime.utc(2026, 11, 13, 9, 5)),
  );

  Future<ShiftController> show(
    WidgetTester tester, {
    ShiftController? use,
    Size size = const Size(390, 900),
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shift = use ?? controller();
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: OpenShiftCard(controller: shift, onClosed: () => closedCalls++),
            ),
          ),
        ),
      ),
    );
    await shift.load();
    await tester.pumpAndSettle();
    return shift;
  }

  setUp(() async {
    api = ShiftApi();
    box = await Hive.openBox<dynamic>('open_shift_test', bytes: Uint8List(0));
    pendingCompletions = [];
    openOnDevice = 0;
    closedCalls = 0;
  });
  tearDown(() => box.close());

  String text(WidgetTester tester, String key) => tester
      .widgetList<Text>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)))
      .map((widget) => widget.data)
      .join(' ');

  testWidgets('ba số máy chủ tính: tiền mặt đã nhận, tiền công, tiền phải nộp', (tester) async {
    await show(tester);
    expect(find.text('Ca đang mở'), findsOneWidget);
    expect(find.text('3 đơn chưa chốt'), findsOneWidget);
    expect(text(tester, 'shift-cash'), contains('1.800.000đ'));
    expect(text(tester, 'shift-wage'), contains('337.000đ'));
    expect(text(tester, 'shift-due'), contains('Tiền phải nộp'));
    expect(text(tester, 'shift-due'), contains('1.463.000đ'));
    // Thanh chia phải nhìn thấy được: các ô màu có chiều cao (lỗi thấy trên máy ảo: thanh không hiện).
    final bars = find.descendant(of: find.byKey(const Key('shift-split')), matching: find.byType(ColoredBox));
    expect(bars, findsNWidgets(3));
    for (final bar in bars.evaluate()) {
      expect(tester.getSize(find.byWidget(bar.widget)).height, 10);
    }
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
    expect(text(tester, 'shift-wage'), contains('337.000đ'), reason: 'đơn chưa gửi không cộng vào tổng');

    pendingCompletions = [];
    api.orders = [];
    await tester.pumpWidget(const SizedBox());
    await show(tester);
    expect(find.text('Chưa có đơn hoàn thành'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('shift-close'))).onPressed, isNull);
  });

  testWidgets('máy chủ báo còn đơn đang giao thì cũng tắt nút', (tester) async {
    api.openCount = 1;
    await show(tester);
    expect(find.text('Còn 1 đơn đang giao, hoàn thành hết mới chốt được ca'), findsOneWidget);
  });

  testWidgets('chốt ca: hỏi lại, báo kết quả, gọi tải lại thu nhập; ca mở về 0', (tester) async {
    await show(tester);
    expect(find.text('Chốt ca (3 đơn)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('shift-close')));
    await tester.pumpAndSettle();
    expect(find.text('Chốt ca với 3 đơn?'), findsOneWidget);
    await tester.tap(find.text('Chốt ca').last);
    await tester.pumpAndSettle();
    expect(api.closes, 1);
    expect(closedCalls, 1);
    expect(find.text('Đã chốt ca: phải nộp 1.463.000đ'), findsOneWidget);
    expect(text(tester, 'shift-cash'), contains('0đ'));
  });

  testWidgets('mất mạng: hiện ba số đã tải gần nhất kèm giờ, Chốt ca tắt; chưa có bản lưu thì báo chưa có mạng', (
    tester,
  ) async {
    final shift = await show(tester);
    api.offline = true;
    await shift.load();
    await tester.pumpAndSettle();
    expect(text(tester, 'shift-cash'), contains('1.800.000đ'));
    expect(find.text('Chưa có mạng · số liệu lúc 16:05'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('shift-close'))).onPressed, isNull);
    expect(find.text('Chưa có mạng, cần có mạng để chốt ca'), findsOneWidget);

    await box.clear();
    await tester.pumpWidget(const SizedBox());
    await show(tester);
    expect(find.text('Chưa có mạng. Cần có mạng để xem và chốt ca.'), findsOneWidget);
  });

  testWidgets('màn 320 điểm chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(320, 640), scale: 1.5);
    expect(tester.takeException(), isNull);
  });
}
