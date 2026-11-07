import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang/app/app_theme.dart';
import 'package:so_giao_hang/data/local/database_service.dart';
import 'package:so_giao_hang/data/models/order_model.dart';
import 'package:so_giao_hang/features/income/presentation/controllers/income_viewmodel.dart';
import 'package:so_giao_hang/features/orders/presentation/controllers/delivery_viewmodel.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

final db = DatabaseService.instance;

/// Gọi trong `main()` của test để mở Hive trong bộ nhớ.
void useTestDatabase() {
  late Directory dir;
  setUpAll(() async {
    dir = await Directory.systemTemp.createTemp('so_giao_hang_test');
    await db.initialize(storagePath: dir.path, inMemory: true);
  });
  tearDownAll(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });
  setUp(() async {
    await db.ordersBox.clear();
    await db.deliveriesBox.clear();
  });
}

DateTime get today {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

Future<OrderModel> addOrder(
  WidgetTester tester,
  String id, {
  String? status,
  String time = '9:00 A.M',
  String note = '',
  String? name,
}) async {
  final order = OrderModel(
    id: id,
    customerId: 'c_$id',
    snapshotTemplateName: 'Gói $id',
    ceremonyDate: today,
    ceremonyTime: time,
    ceremonyAddress: 'Địa chỉ $id',
    importantNote: note,
    totalPrice: 1000000,
    deposit: 200000,
    status: status ?? OrderModel.statusPending,
    snapshotCustomerName: name ?? 'Khách $id',
    snapshotPhoneNumber: '0900000009',
    createdAt: today,
    updatedAt: today,
  );
  await db.ordersBox.put(id, order);
  return order;
}

/// Chờ đọc ghi Hive xong rồi vẽ lại.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  DeliveryViewModel? delivery,
  IncomeViewModel? income,
  List<ChangeNotifierProvider<ChangeNotifier>> extra = const [],
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<DeliveryViewModel>(create: (_) => delivery ?? DeliveryViewModel()),
        ChangeNotifierProvider<IncomeViewModel>(create: (_) => income ?? IncomeViewModel()),
        ...extra,
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: screen,
          ),
        ),
      ),
    ),
  );
  await settle(tester);
}

const testUser = AuthUser(
  id: 'c1',
  fullName: 'Nhân Viên Mẫu',
  phone: '0900000002',
  role: 'COURIER',
  mustChangePassword: false,
);

class FakeStore implements SessionStore {
  StoredSession? value = const StoredSession(token: 't', user: testUser);
  @override
  Future<StoredSession?> read() async => value;
  @override
  Future<void> write(StoredSession session) async => value = session;
  @override
  Future<void> clear() async => value = null;
}

class FakeApi implements ApiClient {
  final calls = <String>[];
  @override
  void Function()? onUnauthorized;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    calls.add('$method $path');
    return path == '/me' ? {...testUser.toJson(), 'isActive': true} : null;
  }
}

Future<SessionController> testSession([FakeApi? api]) async {
  final session = SessionController(api: api ?? FakeApi(), store: FakeStore(), app: 'COURIER_APP');
  await session.start();
  return session;
}
