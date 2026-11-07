import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

const _user = AuthUser(
  id: 'u1',
  fullName: 'Nhân Viên Mẫu',
  phone: '0900000002',
  role: 'COURIER',
  mustChangePassword: false,
);

class _Store implements SessionStore {
  StoredSession? value = const StoredSession(token: 't', user: _user);
  @override
  Future<StoredSession?> read() async => value;
  @override
  Future<void> write(StoredSession session) async => value = session;
  @override
  Future<void> clear() async => value = null;
}

class _Api implements ApiClient {
  bool locked = false;
  @override
  void Function()? onUnauthorized;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (locked) throw const ApiException('UNAUTHENTICATED', 'Hết phiên', 401);
    return {..._user.toJson(), 'isActive': true};
  }
}

void main() {
  testWidgets('phiên hết hạn khi đang ở màn hình mở chồng thì về đăng nhập', (tester) async {
    final api = _Api();
    final controller = SessionController(api: api, store: _Store(), app: 'COURIER_APP');
    await controller.start();

    await tester.pumpWidget(
      MaterialApp(
        home: SessionGate(
          controller: controller,
          title: 'Sổ Giao Hàng',
          signedIn: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('màn hình chồng'))),
              ),
              child: const Text('mở'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    expect(find.text('màn hình chồng'), findsOneWidget);

    api.locked = true;
    await controller.refresh();
    await tester.pumpAndSettle();

    expect(find.text('màn hình chồng'), findsNothing);
    expect(find.byType(LoginForm), findsOneWidget);
    expect(find.text('Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại'), findsOneWidget);
  });
  testWidgets('có màn đăng nhập riêng thì không dựng màn mở đầu', (tester) async {
    final store = _Store()..value = null;
    final controller = SessionController(api: _Api(), store: store, app: 'ADMIN_WEB');
    await controller.start();
    await tester.pumpWidget(
      MaterialApp(
        home: SessionGate(
          controller: controller,
          title: 'Sổ Giao Hàng',
          signedIn: (_) => const Text('màn chính'),
          signedOut: (_) => const Text('đăng nhập riêng'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('đăng nhập riêng'), findsOneWidget);
    expect(find.byKey(const Key('intro-scene')), findsNothing);
  });
}
