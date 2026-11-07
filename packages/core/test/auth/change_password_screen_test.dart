import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

const _json = {
  'id': 'u1',
  'fullName': 'Nhân Viên Mẫu',
  'phone': '0900000002',
  'role': 'COURIER',
  'isActive': true,
  'mustChangePassword': true,
};

class _Store implements SessionStore {
  StoredSession? value = StoredSession(token: 't', user: AuthUser.fromJson(_json));
  @override
  Future<StoredSession?> read() async => value;
  @override
  Future<void> write(StoredSession session) async => value = session;
  @override
  Future<void> clear() async => value = null;
}

class _Api implements ApiClient {
  final requests = <String>[];
  Object? passwordBody;
  Object? passwordError;
  bool changed = false;
  @override
  void Function()? onUnauthorized;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    requests.add('$method $path');
    if (path == '/me/password') {
      passwordBody = body;
      final error = passwordError;
      if (error != null) throw error;
      changed = true;
      return null;
    }
    if (path == '/me') return {..._json, 'mustChangePassword': !changed};
    return null;
  }
}

void main() {
  late _Api api;
  late SessionController controller;

  setUp(() async {
    api = _Api();
    controller = SessionController(api: api, store: _Store(), app: 'COURIER_APP');
    await controller.start();
  });

  Future<void> show(WidgetTester tester, {bool forced = true}) {
    return tester.pumpWidget(
      MaterialApp(home: ChangePasswordScreen(controller: controller, forced: forced)),
    );
  }

  Future<void> fill(WidgetTester tester, String next, String confirm) async {
    await tester.enterText(find.byKey(const Key('password-current')), 'Temp@12345');
    await tester.enterText(find.byKey(const Key('password-new')), next);
    await tester.enterText(find.byKey(const Key('password-confirm')), confirm);
    await tester.tap(find.byKey(const Key('password-submit')));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('hai ô mật khẩu mới phải khớp', (tester) async {
    await show(tester);
    await fill(tester, 'NewPass@123', 'Khac@1234');
    expect(find.text('Mật khẩu xác nhận không khớp'), findsOneWidget);
    expect(api.passwordBody, isNull);
  });

  testWidgets('ô trống thì báo lỗi', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('password-submit')));
    await tester.pump();
    expect(find.text('Vui lòng nhập đủ các ô'), findsOneWidget);
  });

  testWidgets('gửi đúng dữ liệu và hết trạng thái phải đổi mật khẩu', (tester) async {
    await show(tester);
    await fill(tester, 'NewPass@123', 'NewPass@123');
    expect(api.passwordBody, {'currentPassword': 'Temp@12345', 'newPassword': 'NewPass@123'});
    expect(controller.status, SessionStatus.signedIn);
  });

  testWidgets('hiện lý do từ backend', (tester) async {
    api.passwordError = const ApiException('WEAK_PASSWORD', 'Mật khẩu phải có ít nhất 8 ký tự', 400);
    await show(tester);
    await fill(tester, 'Ab1@', 'Ab1@');
    expect(find.text('Mật khẩu phải có ít nhất 8 ký tự'), findsOneWidget);
  });

  testWidgets('lỗi kết nối được báo riêng', (tester) async {
    api.passwordError = const ConnectionException();
    await show(tester);
    await fill(tester, 'NewPass@123', 'NewPass@123');
    expect(find.text('Không kết nối được máy chủ, vui lòng thử lại'), findsOneWidget);
  });

  testWidgets('bắt buộc đổi thì có giải thích và đăng xuất được', (tester) async {
    await show(tester);
    expect(find.text('Bạn cần đổi mật khẩu tạm trước khi tiếp tục'), findsOneWidget);
    await tester.tap(find.text('Đăng xuất'));
    await tester.pump();
    await tester.pump();
    expect(api.requests, contains('POST /auth/logout'));
  });

  testWidgets('tự đổi thì không hiện giải thích bắt buộc', (tester) async {
    await show(tester, forced: false);
    expect(find.text('Bạn cần đổi mật khẩu tạm trước khi tiếp tục'), findsNothing);
  });
}
