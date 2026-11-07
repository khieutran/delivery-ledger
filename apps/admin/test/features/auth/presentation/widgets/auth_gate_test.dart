import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/auth/presentation/widgets/auth_gate.dart';
import 'package:so_giao_hang_admin/features/staff/data/staff_repository.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

const admin = AuthUser(
  id: 'a1',
  fullName: 'Quản Lý Mẫu',
  phone: '0900000001',
  role: 'ADMIN',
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
    if (path == '/me') return {...admin.toJson(), 'isActive': true};
    return null;
  }
}

class TemporaryApi extends FakeApi {
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    return {...admin.toJson(), 'isActive': true, 'mustChangePassword': true};
  }
}

class LoginApi extends FakeApi {
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (path == '/auth/login') return {'token': 'new', 'user': {...admin.toJson(), 'isActive': true}};
    return super.request(method, path, token: token, body: body);
  }
}

final staffRepository = StaffRepository(api: FakeApi(), token: () => null);

Future<HealthResult> healthy() async => const HealthResult(HealthState.connected, version: '0.1.0');

void main() {
  testWidgets('chưa đăng nhập chỉ thấy màn hình đăng nhập', (tester) async {
    final controller = SessionController(api: FakeApi(), store: FakeStore(), app: 'ADMIN_WEB');
    await controller.start();
    await tester.pumpWidget(MaterialApp(home: AuthGate(controller: controller, check: healthy, staffRepository: staffRepository)));
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsOneWidget);
    expect(find.byKey(const Key('login-brand')), findsOneWidget);
    expect(find.byKey(const Key('intro-start')), findsNothing);
    expect(find.byType(ConnectionStatusView), findsNothing);
  });

  testWidgets('còn mật khẩu tạm thì chỉ thấy màn hình đổi mật khẩu', (tester) async {
    final controller = SessionController(
      api: TemporaryApi(),
      store: FakeStore(const StoredSession(token: 't', user: admin)),
      app: 'ADMIN_WEB',
    );
    await controller.start();
    await tester.pumpWidget(MaterialApp(home: AuthGate(controller: controller, check: healthy, staffRepository: staffRepository)));
    await tester.pumpAndSettle();
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
    expect(find.byType(ConnectionStatusView), findsNothing);
  });

  testWidgets('đã đăng nhập thấy tên và đăng xuất được', (tester) async {
    final controller = SessionController(
      api: FakeApi(),
      store: FakeStore(const StoredSession(token: 't', user: admin)),
      app: 'ADMIN_WEB',
    );
    await controller.start();
    await tester.pumpWidget(MaterialApp(home: AuthGate(controller: controller, check: healthy, staffRepository: staffRepository)));
    await tester.pumpAndSettle();
    expect(find.text('Quản Lý Mẫu'), findsOneWidget);

    await tester.tap(find.byTooltip('Đăng xuất'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginForm), findsOneWidget);
    expect(find.byKey(const Key('intro-start')), findsNothing);
  });

  testWidgets('đăng nhập xong vào thẳng màn chính, không có hoạt ảnh', (tester) async {
    final controller = SessionController(api: LoginApi(), store: FakeStore(), app: 'ADMIN_WEB');
    await controller.start();
    await tester.pumpWidget(MaterialApp(home: AuthGate(controller: controller, check: healthy, staffRepository: staffRepository)));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('login-phone')), '0900000001');
    await tester.enterText(find.byKey(const Key('login-password')), 'SoGiaoHang@2026');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();
    await tester.pump();
    expect(find.byType(LoginForm), findsNothing);
    expect(find.text('Quản Lý Mẫu'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
