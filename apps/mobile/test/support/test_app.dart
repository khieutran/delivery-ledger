import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/app/app_theme.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: screen,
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
    if (path == '/me') return {...testUser.toJson(), 'isActive': true};
    if (path.startsWith('/me/orders')) return {'items': <dynamic>[], 'serverTime': '2026-11-08T02:00:00Z'};
    if (path.startsWith('/me/income/day')) {
      return {
        'day': path.split('=').last,
        'wageVnd': 0,
        'pending': false,
        'orders': <dynamic>[],
        'shifts': <dynamic>[],
      };
    }
    if (path.startsWith('/me/income/month')) {
      return {'month': path.split('=').last, 'days': <dynamic>[], 'shifts': <dynamic>[]};
    }
    return null;
  }
}

Future<SessionController> testSession([FakeApi? api]) async {
  final session = SessionController(api: api ?? FakeApi(), store: FakeStore(), app: 'COURIER_APP');
  await session.start();
  return session;
}
