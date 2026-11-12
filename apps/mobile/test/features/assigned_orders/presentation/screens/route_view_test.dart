import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/app/app_theme.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/route_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/screens/route_view.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/lifted_card.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';


Map<String, dynamic> stop(String id, String time, {String address = ''}) => {
  'id': id,
  'code': 'DH$id',
  'status': 'CONTACTED',
  'customerName': 'Khách $id',
  'phones': ['0900000911'],
  'district': 'Quận 3',
  'address': address.isEmpty ? '$id Lê Lợi' : address,
  'ceremonyDate': '2026-11-12',
  'ceremonyTime': time,
};

class RouteApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  String status = 'UNCONFIRMED';
  List<String> reasons = [];
  String companyAddress = '1 Nguyễn Huệ, Quận 1';
  List<Map<String, dynamic>> stops = [stop('000001', '09:00'), stop('000002', '10:30'), stop('000003', '13:00')];
  Object? confirmed;
  bool offline = false;

  Map<String, dynamic> get route => {
    'day': '2026-11-12',
    'company': {'name': 'Công ty Mẫu', 'address': companyAddress},
    'nearMinutes': 60,
    'status': status,
    'confirmedAt': status == 'UNCONFIRMED' ? null : '2026-11-11T03:15:00.000Z',
    'reasons': reasons,
    'stops': stops,
  };

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (offline) throw const ConnectionException();
    if (method == 'POST') {
      confirmed = body;
      final ids = ((body as Map)['orderIds'] as List).cast<String>();
      stops = [for (final id in ids) stops.firstWhere((item) => item['id'] == id)];
      status = 'CONFIRMED';
      reasons = [];
    }
    return route;
  }
}

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late RouteApi api;
  late List<Uri> opened;
  late List<(String, String)> rejected;
  (VoidCallback?, VoidCallback?)? moves;
  late List<CourierRoute> changed;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('route_view_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('assigned_orders', bytes: Uint8List(0));
    api = RouteApi();
    opened = [];
    rejected = [];
    moves = null;
    changed = [];
  });
  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<void> show(
    WidgetTester tester, {
    Size size = const Size(400, 1800),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: RouteView(
              repository: RouteRepository(api: api, box: box, token: () => 't'),
              day: DateTime(2026, 11, 12),
              onOpen: (order, {onMoveUp, onMoveDown}) async {
                moves = (onMoveUp, onMoveDown);
              },
              onReject: (CourierOrder order, String reason) async {
                rejected.add((order.code, reason));
                return false;
              },
              launch: (uri) async {
                opened.add(uri);
                return true;
              },
              onChanged: changed.add,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Giữ lâu thẻ rồi kéo dọc [dy] điểm.
  Future<void> drag(WidgetTester tester, String id, double dy) async {
    final gesture = await tester.startGesture(tester.getCenter(find.text('Khách $id')));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 100));
    for (var step = 0; step < 10; step++) {
      await gesture.moveBy(Offset(0, dy / 10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  double height(WidgetTester tester, String id) => tester.getSize(find.byKey(Key('delivery-card-$id'))).height + 12;

  List<String> order(WidgetTester tester) =>
      tester.widgetList<Text>(find.textContaining(RegExp(r'^Khách \d'))).map((text) => text.data!).toList();

  testWidgets('hiện tuyến đánh số, dòng chặng ghi điểm đi, trạng thái Chưa chốt', (tester) async {
    await show(tester);
    expect(order(tester), ['Khách 000001', 'Khách 000002', 'Khách 000003']);
    expect(find.text('Chưa chốt'), findsOneWidget);
    // Không còn dòng "Từ …" khi không có cảnh báo; không có Xuất phát, Lên, Xuống, tay kéo.
    expect(find.textContaining('Từ '), findsNothing);
    expect(find.descendant(of: find.byKey(const Key('delivery-card-000001')), matching: find.text('1')), findsOneWidget);
    expect(find.byKey(const Key('run-start-000001')), findsNothing);
    expect(find.byIcon(Icons.drag_indicator), findsNothing);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsNothing);
    expect(find.byKey(const Key('route-no-company')), findsNothing);
  });

  testWidgets('Chỉ đường: chặng đầu từ công ty, chặng sau từ đơn trước', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('run-maps-000001')));
    await tester.tap(find.byKey(const Key('run-maps-000002')));
    expect(opened[0].queryParameters['origin'], '1 Nguyễn Huệ, Quận 1');
    expect(opened[0].queryParameters['destination'], '000001 Lê Lợi, Quận 3, TP. Hồ Chí Minh');
    expect(opened[1].queryParameters['origin'], '000001 Lê Lợi, Quận 3, TP. Hồ Chí Minh');
    expect(opened[1].queryParameters['destination'], '000002 Lê Lợi, Quận 3, TP. Hồ Chí Minh');
  });

  testWidgets('Xem cả tuyến mở một đường link qua mọi điểm', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('route-whole')));
    expect(opened.single.queryParameters['origin'], '1 Nguyễn Huệ, Quận 1');
    expect(opened.single.queryParameters['waypoints']!.split('|'), hasLength(2));
  });

  testWidgets('tuyến dài chia phần để chọn', (tester) async {
    api.stops = [for (var i = 10; i < 22; i++) stop('0000$i', '${i.toString().padLeft(2, '0')}:00')];
    await show(tester);
    await tester.tap(find.byKey(const Key('route-whole')));
    await tester.pumpAndSettle();
    expect(find.text('Phần 2'), findsOneWidget);
    expect(find.text('Từ công ty tới đơn 9'), findsOneWidget);
    expect(find.text('Từ đơn 9 tới đơn 12'), findsOneWidget);
    await tester.tap(find.byKey(const Key('route-part-1')));
    expect(opened.single.queryParameters['origin'], '000018 Lê Lợi, Quận 3, TP. Hồ Chí Minh');
  });

  testWidgets('kéo thẻ ở Xem tuyến: rung nhẹ khi bắt đầu, thẻ nổi lên có bóng (specs/010 US3)', (tester) async {
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await show(tester);
    expect(tester.widget<ReorderableListView>(find.byType(ReorderableListView)).proxyDecorator, liftedCardDecorator);
    await drag(tester, '000001', height(tester, '000002') + 10);
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    expect(order(tester), ['Khách 000002', 'Khách 000001', 'Khách 000003']);
  });

  testWidgets('giữ lâu kéo đổi thứ tự, hiện cảnh báo Sai thứ tự giờ, rồi Chốt tuyến gửi đúng thứ tự', (tester) async {
    await show(tester);
    await drag(tester, '000001', height(tester, '000002') + 10);
    expect(order(tester), ['Khách 000002', 'Khách 000001', 'Khách 000003']);
    expect(find.text('• Bạn vừa đổi thứ tự'), findsOneWidget);
    expect(find.byKey(const Key('route-warning-000001')), findsOneWidget);
    expect(find.text('Sai thứ tự giờ'), findsOneWidget);

    await tester.tap(find.byKey(const Key('route-confirm')));
    await tester.pumpAndSettle();
    expect((api.confirmed! as Map)['orderIds'], ['000002', '000001', '000003']);
    expect(find.text('Đã chốt lúc 10:15'), findsOneWidget);
    expect(find.text('Đã chốt tuyến.'), findsOneWidget);
    expect(changed.last.status, RouteStatus.confirmed);
  });

  testWidgets('mở chi tiết có Đưa lên trước, Đưa xuống sau; trình đọc màn hình có thao tác thay kéo', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester);
    await tester.tap(find.text('Khách 000002'));
    await tester.pumpAndSettle();
    expect(moves!.$1, isNotNull);
    moves!.$2!();
    await tester.pumpAndSettle();
    expect(order(tester), ['Khách 000001', 'Khách 000003', 'Khách 000002']);
    await tester.tap(find.text('Khách 000001'));
    expect(moves!.$1, isNull, reason: 'đơn đầu không đưa lên được');
    final data = tester.getSemantics(find.byKey(const Key('delivery-card-000003'))).getSemanticsData();
    final labels = [for (final id in data.customSemanticsActionIds ?? <int>[]) CustomSemanticsAction.getAction(id)!.label];
    expect(labels, containsAll(['Đưa lên trước', 'Đưa xuống sau']));
    semantics.dispose();
  });

  testWidgets('Cần chốt lại ghi lý do', (tester) async {
    api.status = 'NEEDS_RECONFIRM';
    api.reasons = ['Có 1 đơn mới', 'DH000009 không còn trong tuyến'];
    await show(tester);
    expect(find.text('Cần chốt lại'), findsOneWidget);
    expect(find.text('• Có 1 đơn mới'), findsOneWidget);
    expect(find.text('• DH000009 không còn trong tuyến'), findsOneWidget);
  });

  testWidgets('đã chốt thì nút Chốt tuyến tắt tới khi đổi thứ tự', (tester) async {
    api.status = 'CONFIRMED';
    await show(tester);
    expect(tester.widget<FilledButton>(find.byKey(const Key('route-confirm'))).onPressed, isNull);
    await drag(tester, '000001', height(tester, '000002') + 10);
    expect(find.text('Cần chốt lại'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('route-confirm'))).onPressed, isNotNull);
  });

  testWidgets('mất mạng thì xem bản sao kèm giờ lưu', (tester) async {
    final repository = RouteRepository(api: api, box: box, token: () => 't');
    await tester.runAsync(() => repository.load(DateTime(2026, 11, 12)));
    api.offline = true;
    await show(tester);
    expect(find.textContaining('Đang xem tuyến lưu lúc'), findsOneWidget);
    expect(order(tester), hasLength(3));
  });

  testWidgets('chưa có địa chỉ công ty thì nhắc một lần và chặng đầu không có điểm đi', (tester) async {
    api.companyAddress = '';
    await show(tester);
    expect(find.byKey(const Key('route-no-company')), findsOneWidget);
    await tester.tap(find.byKey(const Key('run-maps-000001')));
    expect(opened.single.queryParameters.containsKey('origin'), isFalse);
  });

  testWidgets('mất mạng khi chốt thì báo cần mạng', (tester) async {
    await show(tester);
    api.offline = true;
    await drag(tester, '000001', height(tester, '000002') + 10);
    await tester.tap(find.byKey(const Key('route-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Cần có mạng để chốt tuyến. Thử lại khi có mạng.'), findsOneWidget);
  });

  testWidgets('cảnh báo Sát giờ, Cùng địa chỉ; Từ chối mở với lý do gợi ý', (tester) async {
    api.stops = [
      stop('000001', '09:00'),
      stop('000002', '09:40'),
      stop('000003', '12:00', address: '000002 Lê Lợi'),
    ];
    await show(tester);
    expect(find.text('Sát giờ'), findsOneWidget);
    expect(find.text('Cùng địa chỉ'), findsOneWidget);
    expect(find.byKey(const Key('route-reject-000003')), findsNothing);
    await tester.tap(find.byKey(const Key('route-reject-000002')));
    await tester.pumpAndSettle();
    expect(rejected.single, ('DH000002', 'Sát giờ đơn DH000001'));
  });

  testWidgets('màn 320 điểm, chữ 1,5 lần không tràn', (tester) async {
    api.stops = [stop('000001', '09:00'), stop('000002', '09:40')];
    await show(tester, size: const Size(320, 640), textScale: 1.5);
    expect(tester.takeException(), isNull);
  });
}
