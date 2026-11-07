import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang/features/connection/presentation/screens/connection_check_screen.dart';
import 'package:so_giao_hang/presentation/screens/delivery/delivery_screen_v2.dart';
import 'package:so_giao_hang/presentation/screens/delivery/delivery_viewmodel.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  testWidgets('mở được màn hình kiểm tra kết nối từ màn hình giao hàng', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => DeliveryViewModel(),
        child: MaterialApp(
          home: DeliveryScreenV2(
            healthCheck: () async =>
                const HealthResult(HealthState.connected, version: '0.1.0'),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Kiểm tra kết nối'));
    await tester.pumpAndSettle();

    expect(find.byType(ConnectionCheckScreen), findsOneWidget);
    expect(find.text('Đã kết nối máy chủ'), findsOneWidget);
    expect(find.text('Phiên bản: 0.1.0'), findsOneWidget);
  });

  testWidgets('bấm đăng xuất ở màn hình giao hàng thì phiên kết thúc', (tester) async {
    final store = _FakeStore();
    final api = _FakeApi();
    final session = SessionController(api: api, store: store, app: 'COURIER_APP');
    await session.start();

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

    await tester.tap(find.byTooltip('Đăng xuất'));
    await tester.pump();

    expect(api.calls, contains('POST /auth/logout'));
    expect(session.status, SessionStatus.signedOut);
    expect(store.value, isNull);
  });
}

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
