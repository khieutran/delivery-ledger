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
  return MaterialApp(home: LoginScreen(controller: controller, title: 'Sổ Giao Hàng'));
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

  Future<void> showAt(WidgetTester tester, Size size, {double textScale = 1, double keyboard = 0}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: LoginScreen(controller: controller, title: 'Sổ Giao Hàng'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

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

  testWidgets('màn rộng chia đôi, màn điện thoại xếp dọc', (tester) async {
    await showAt(tester, const Size(1440, 900));
    final wide = tester.getTopLeft(find.byKey(const Key('login-submit')));
    expect(find.byKey(const Key('login-brand')), findsOneWidget);
    expect(tester.getTopRight(find.byKey(const Key('login-brand'))).dx, lessThanOrEqualTo(wide.dx));

    await showAt(tester, const Size(390, 844));
    expect(tester.getBottomLeft(find.byKey(const Key('login-brand'))).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byKey(const Key('login-phone'))).dy));
  });

  testWidgets('bàn phím mở thì khối thương hiệu thu gọn, nút vẫn với tới được', (tester) async {
    await showAt(tester, const Size(390, 844));
    final open = tester.getSize(find.byKey(const Key('login-brand'))).height;
    await showAt(tester, const Size(390, 844), keyboard: 320);
    expect(tester.getSize(find.byKey(const Key('login-brand'))).height, lessThan(open));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.byKey(const Key('login-submit'))).dy, lessThanOrEqualTo(844));
  });

  for (final (name, size) in [
    ('điện thoại nhỏ', const Size(320, 568)),
    ('điện thoại thường', const Size(390, 844)),
    ('máy tính', const Size(1440, 900)),
  ]) {
    testWidgets('$name với chữ phóng to 1,5 lần không tràn', (tester) async {
      await showAt(tester, size, textScale: 1.5);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('vùng bấm của nút và ô nhập đủ lớn', (tester) async {
    await showAt(tester, const Size(390, 844));
    expect(tester.getSize(find.byKey(const Key('login-submit'))).height, greaterThanOrEqualTo(56));
    expect(tester.getSize(find.byKey(const Key('login-phone'))).height, greaterThanOrEqualTo(48));
  });

  testWidgets('hiện lời giải thích khi phiên hết hạn', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          controller: controller,
          title: 'Sổ Giao Hàng',
          notice: 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại',
        ),
      ),
    );
    expect(find.text('Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại'), findsOneWidget);
  });
}
