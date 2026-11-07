import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang/presentation/screens/delivery/delivery_screen_v2.dart';
import 'package:so_giao_hang/presentation/screens/delivery/delivery_viewmodel.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

const _user = AuthUser(
  id: 'c1',
  fullName: 'Nhân Viên Mẫu',
  phone: '0900000002',
  role: 'COURIER',
  mustChangePassword: false,
);

class _FakeStore implements SessionStore {
  StoredSession? value = const StoredSession(token: 't', user: _user);
  @override
  Future<StoredSession?> read() async => value;
  @override
  Future<void> write(StoredSession session) async => value = session;
  @override
  Future<void> clear() async => value = null;
}

class _FakeApi implements ApiClient {
  final calls = <String>[];
  @override
  void Function()? onUnauthorized;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    calls.add('$method $path');
    return path == '/me' ? {..._user.toJson(), 'isActive': true} : null;
  }
}

void main() {
  late _FakeApi api;
  late _FakeStore store;
  late SessionController session;

  setUp(() async {
    api = _FakeApi();
    store = _FakeStore();
    session = SessionController(api: api, store: store, app: 'COURIER_APP');
    await session.start();
  });

  Future<void> openProfile(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: session),
          ChangeNotifierProvider(create: (_) => DeliveryViewModel()),
        ],
        child: const MaterialApp(home: DeliveryScreenV2()),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Hồ sơ'));
    await tester.pumpAndSettle();
  }

  testWidgets('mở hồ sơ từ màn hình giao hàng', (tester) async {
    await openProfile(tester);
    expect(find.text('Nhân Viên Mẫu'), findsOneWidget);
    expect(find.text('0900000002'), findsOneWidget);
  });

  testWidgets('đăng xuất từ hồ sơ thì phiên kết thúc', (tester) async {
    await openProfile(tester);
    await tester.tap(find.text('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('POST /auth/logout'));
    expect(session.status, SessionStatus.signedOut);
    expect(store.value, isNull);
  });

  testWidgets('mở được màn hình đổi mật khẩu từ hồ sơ', (tester) async {
    await openProfile(tester);
    await tester.tap(find.text('Đổi mật khẩu'));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
  });
}
