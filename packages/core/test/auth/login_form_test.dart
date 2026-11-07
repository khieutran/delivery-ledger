import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class FakeStore implements SessionStore {
  @override
  Future<StoredSession?> read() async => null;
  @override
  Future<void> write(StoredSession session) async {}
  @override
  Future<void> clear() async {}
}

class FakeApi implements ApiClient {
  Future<dynamic> Function()? handler;
  int calls = 0;
  @override
  void Function()? onUnauthorized;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) {
    calls++;
    return handler!();
  }
}

Widget host(SessionController controller) {
  return MaterialApp(home: Scaffold(body: SingleChildScrollView(child: LoginForm(controller: controller))));
}

void main() {
  late FakeApi api;
  late SessionController controller;

  setUp(() {
    api = FakeApi();
    controller = SessionController(api: api, store: FakeStore(), app: 'COURIER_APP');
  });

  Future<void> fillAndSubmit(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('login-phone')), '0900000002');
    await tester.enterText(find.byKey(const Key('login-password')), 'SoGiaoHang@2026');
    await tester.tap(find.text('Đăng nhập'));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('ô trống thì báo lỗi và không gọi backend', (tester) async {
    await tester.pumpWidget(host(controller));
    await tester.tap(find.text('Đăng nhập'));
    await tester.pump();
    expect(find.text('Vui lòng nhập số điện thoại và mật khẩu'), findsOneWidget);
    expect(api.calls, 0);
  });

  testWidgets('hiện thông báo lỗi từ backend', (tester) async {
    api.handler = () async => throw const ApiException('INVALID_CREDENTIALS', 'Sai thông tin đăng nhập', 401);
    await tester.pumpWidget(host(controller));
    await fillAndSubmit(tester);
    expect(find.text('Sai thông tin đăng nhập'), findsOneWidget);
  });

  testWidgets('lỗi kết nối được báo riêng', (tester) async {
    api.handler = () async => throw const ConnectionException();
    await tester.pumpWidget(host(controller));
    await fillAndSubmit(tester);
    expect(find.text('Không kết nối được máy chủ, vui lòng thử lại'), findsOneWidget);
  });

  testWidgets('khóa nút khi đang gửi', (tester) async {
    api.handler = () => Future<dynamic>.delayed(
          const Duration(seconds: 1),
          () => throw const ConnectionException(),
        );
    await tester.pumpWidget(host(controller));
    await tester.enterText(find.byKey(const Key('login-phone')), '0900000002');
    await tester.enterText(find.byKey(const Key('login-password')), 'SoGiaoHang@2026');
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pump();
    final button = tester.widget<ElevatedButton>(find.byKey(const Key('login-submit')));
    expect(button.onPressed, isNull);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    final after = tester.widget<ElevatedButton>(find.byKey(const Key('login-submit')));
    expect(after.onPressed, isNotNull);
  });

  testWidgets('bấm nút mắt thì hiện rồi ẩn mật khẩu', (tester) async {
    await tester.pumpWidget(host(controller));
    bool obscured() => tester.widget<TextField>(find.byKey(const Key('login-password'))).obscureText;

    expect(obscured(), isTrue);
    await tester.tap(find.byTooltip('Hiện mật khẩu'));
    await tester.pump();
    expect(obscured(), isFalse);
    await tester.tap(find.byTooltip('Ẩn mật khẩu'));
    await tester.pump();
    expect(obscured(), isTrue);
  });

  testWidgets('có nhãn hiển thị và hỗ trợ trình quản lý mật khẩu', (tester) async {
    await tester.pumpWidget(host(controller));
    expect(find.text('Số điện thoại'), findsOneWidget);
    expect(find.text('Mật khẩu'), findsOneWidget);
    expect(find.byType(AutofillGroup), findsOneWidget);
    final phone = tester.widget<TextField>(find.byKey(const Key('login-phone')));
    final password = tester.widget<TextField>(find.byKey(const Key('login-password')));
    expect(phone.autofillHints, contains(AutofillHints.telephoneNumber));
    expect(password.autofillHints, contains(AutofillHints.password));
  });

  testWidgets('hiện lời giải thích khi phiên hết hạn', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoginForm(
            controller: controller,
            notice: 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại',
          ),
        ),
      ),
    );
    expect(find.text('Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại'), findsOneWidget);
  });
}
