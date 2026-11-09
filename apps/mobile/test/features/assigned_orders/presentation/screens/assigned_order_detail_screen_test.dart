import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/contact_queue.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/screens/assigned_order_detail_screen.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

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
}
