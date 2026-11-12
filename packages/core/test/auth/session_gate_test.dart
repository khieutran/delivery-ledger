import 'dart:async';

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
  bool temporary = false;
  @override
  void Function()? onUnauthorized;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (locked) throw const ApiException('UNAUTHENTICATED', 'Hết phiên', 401);
    final user = {..._user.toJson(), 'isActive': true, 'mustChangePassword': temporary};
    return path == '/auth/login' ? {'token': 'new', 'user': user} : user;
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

  group('tải sẵn trước khi vào màn chính (specs/010 R1)', () {
    late _Api api;
    late Completer<void> loading;
    late int calls;

    Future<SessionController> show(
      WidgetTester tester, {
      StoredSession? stored,
      bool withPrepare = true,
      bool fail = false,
    }) async {
      api = _Api();
      loading = Completer<void>();
      calls = 0;
      final store = _Store()..value = stored;
      final controller = SessionController(api: api, store: store, app: 'COURIER_APP');
      await controller.start();
      await tester.pumpWidget(
        MaterialApp(
          home: SessionGate(
            controller: controller,
            title: 'Sổ Giao Hàng',
            signedIn: (_) => const Text('màn chính'),
            prepare: withPrepare
                ? () {
                    calls++;
                    return fail ? Future<void>.error(Exception('lỗi tải')) : loading.future;
                  }
                : null,
          ),
        ),
      );
      return controller;
    }

    testWidgets('chưa tải xong thì chưa dựng màn chính và có vòng tải; xong thì vào', (tester) async {
      await show(
        tester,
        stored: const StoredSession(token: 't', user: _user),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('màn chính'), findsNothing);
      expect(find.byKey(const Key('intro-loading')), findsOneWidget);
      loading.complete();
      await tester.pumpAndSettle();
      expect(find.text('màn chính'), findsOneWidget);
      expect(find.byKey(const Key('intro-loading')), findsNothing);
      expect(calls, 1);
    });

    testWidgets('tải lỗi vẫn vào màn chính', (tester) async {
      await show(
        tester,
        stored: const StoredSession(token: 't', user: _user),
        fail: true,
      );
      await tester.pumpAndSettle();
      expect(find.text('màn chính'), findsOneWidget);
    });

    testWidgets('quá 8 giây chưa xong vẫn vào màn chính', (tester) async {
      await show(
        tester,
        stored: const StoredSession(token: 't', user: _user),
      );
      await tester.pump(const Duration(seconds: 7));
      expect(find.text('màn chính'), findsNothing);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('màn chính'), findsOneWidget);
    });

    testWidgets('làm mới phiên không tải lại lần nữa; đăng xuất rồi vào lại thì tải lại', (tester) async {
      final controller = await show(
        tester,
        stored: const StoredSession(token: 't', user: _user),
      );
      loading.complete();
      await tester.pumpAndSettle();
      await controller.refresh();
      await tester.pumpAndSettle();
      expect(calls, 1);
      await controller.logout();
      await tester.pumpAndSettle();
      await controller.login('0900000002', 'x');
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.text('màn chính'), findsOneWidget);
    });

    testWidgets('phải đổi mật khẩu thì không tải sẵn', (tester) async {
      final controller = await show(tester);
      api.temporary = true;
      await controller.login('0900000002', 'x');
      await tester.pumpAndSettle();
      expect(calls, 0);
      expect(find.byType(ChangePasswordScreen), findsOneWidget);
    });

    testWidgets('không truyền prepare thì vào thẳng như cũ', (tester) async {
      await show(
        tester,
        stored: const StoredSession(token: 't', user: _user),
        withPrepare: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('màn chính'), findsOneWidget);
    });
  });
}
