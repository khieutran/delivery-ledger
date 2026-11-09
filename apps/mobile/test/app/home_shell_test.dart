import 'dart:typed_data';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/app/home_shell.dart';
import 'package:so_giao_hang/features/assigned_orders/data/contact_queue.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_orders_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/assigned_orders_controller.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../support/test_app.dart';

void main() {
  late Directory directory;
  late Box<dynamic> ordersBox, contactsBox;
  late FakeApi api;
  late SessionController session;
  late AssignedOrdersController orders;
  late ContactQueue contacts;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('shell_test');
    Hive.init(directory.path);
    ordersBox = await Hive.openBox<dynamic>('assigned_orders', bytes: Uint8List(0));
    contactsBox = await Hive.openBox<dynamic>('pending_contacts', bytes: Uint8List(0));
    api = FakeApi();
    session = await testSession(api);
    contacts = ContactQueue(api: api, box: contactsBox, token: () => session.token);
    orders = AssignedOrdersController(
      CourierOrdersRepository(api: api, box: ordersBox, token: () => session.token),
      queue: contacts,
    );
  });
  tearDown(() async {
    contacts.dispose();
    orders.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  testWidgets('chỉ còn hai tab Đơn và Khác', (tester) async {
    await pumpScreen(tester, HomeShell(session: session, orders: orders, contacts: contacts));
    expect(find.text('Giao Hàng'), findsOneWidget);
    expect(find.text('Khác'), findsOneWidget);
    expect(find.text('Thu Nhập'), findsNothing);
    expect(find.text('Bắt đầu ca'), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);
    await tester.tap(find.byKey(const Key('tab-more')));
    await settle(tester);
    expect(find.text('Hồ sơ'), findsOneWidget);
  });

  testWidgets('thanh tab không tràn với chữ 1,5 lần', (tester) async {
    await pumpScreen(
      tester,
      HomeShell(session: session, orders: orders, contacts: contacts),
      size: const Size(320, 568),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('đăng xuất xóa hai box', (tester) async {
    await ordersBox.put('snapshot', {'fetchedAt': '2026-11-08T02:00:00Z', 'orders': <dynamic>[]});
    await contactsBox.put('items', <String>[]);
    await pumpScreen(tester, HomeShell(session: session, orders: orders, contacts: contacts));
    await tester.tap(find.byKey(const Key('tab-more')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('more-logout')));
    await settle(tester);
    expect(ordersBox.isEmpty, isTrue);
    expect(contactsBox.isEmpty, isTrue);
  });
}
