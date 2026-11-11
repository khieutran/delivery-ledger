import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/auth/presentation/widgets/auth_gate.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

const courier = AuthUser(
  id: 'c1',
  fullName: 'Nhân Viên Mẫu',
  phone: '0900000002',
  role: 'COURIER',
  mustChangePassword: false,
);

class FakeStore implements SessionStore {
  FakeStore([this.value]);
  StoredSession? value;
  @override
  Future<StoredSession?> read() async => value;
  @override
  Future<void> write(StoredSession session) async => value = session;
  @override
  Future<void> clear() async => value = null;
}

class FakeApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    return {...courier.toJson(), 'isActive': true};
  }
}

class TemporaryApi extends FakeApi {
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    return {...courier.toJson(), 'isActive': true, 'mustChangePassword': true};
  }
}

Widget gate(SessionController controller, {Future<void> Function()? prepare}) {
  return MaterialApp(
    home: AuthGate(controller: controller, prepare: prepare, child: const Text('màn hình làm việc')),
  );
}

void main() {
  testWidgets('chưa đăng nhập thì không dựng màn hình làm việc', (tester) async {
    final controller = SessionController(api: FakeApi(), store: FakeStore(), app: 'COURIER_APP');
    await controller.start();
    await tester.pumpWidget(gate(controller));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('intro-start')), findsOneWidget);
    expect(find.text('màn hình làm việc'), findsNothing);
  });

  testWidgets('còn mật khẩu tạm thì chưa vào được màn hình làm việc', (tester) async {
    final controller = SessionController(
      api: TemporaryApi(),
      store: FakeStore(const StoredSession(token: 't', user: courier)),
      app: 'COURIER_APP',
    );
    await controller.start();
    await tester.pumpWidget(gate(controller));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
    expect(find.text('màn hình làm việc'), findsNothing);
  });

  testWidgets('đã đăng nhập thì vào màn hình làm việc', (tester) async {
    final controller = SessionController(
      api: FakeApi(),
      store: FakeStore(const StoredSession(token: 't', user: courier)),
      app: 'COURIER_APP',
    );
    await controller.start();
    await tester.pumpWidget(gate(controller));
    await tester.pumpAndSettle();
    expect(find.text('màn hình làm việc'), findsOneWidget);
    expect(find.byKey(const Key('intro-start')), findsNothing);
  });

  testWidgets('tải sẵn đơn trước khi dựng màn hình làm việc (specs/010 R1)', (tester) async {
    final controller = SessionController(
      api: FakeApi(),
      store: FakeStore(const StoredSession(token: 't', user: courier)),
      app: 'COURIER_APP',
    );
    await controller.start();
    var calls = 0;
    final loaded = Completer<void>();
    await tester.pumpWidget(
      gate(
        controller,
        prepare: () {
          calls++;
          return loaded.future;
        },
      ),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(calls, 1);
    expect(find.text('màn hình làm việc'), findsNothing);
    loaded.complete();
    await tester.pumpAndSettle();
    expect(find.text('màn hình làm việc'), findsOneWidget);
  });
}
