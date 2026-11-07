import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/auth/presentation/screens/login_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class _Store implements SessionStore {
  @override
  Future<StoredSession?> read() async => null;
  @override
  Future<void> write(StoredSession session) async {}
  @override
  Future<void> clear() async {}
}

class _Api implements ApiClient {
  @override
  void Function()? onUnauthorized;
  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async => null;
}

void main() {
  final brand = find.byKey(const Key('login-brand'));

  Future<void> show(WidgetTester tester, Size size, {double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = SessionController(api: _Api(), store: _Store(), app: 'ADMIN_WEB');
    await controller.start();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: LoginPage(controller: controller, title: 'Sổ Giao Hàng'),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('màn rộng chia hai cột, thương hiệu trái, form phải', (tester) async {
    await show(tester, const Size(1440, 900));
    expect(tester.getRect(brand).left, 0);
    expect(tester.getRect(brand).height, 900);
    expect(tester.getCenter(find.byType(LoginForm)).dx, greaterThan(tester.getRect(brand).right));
  });

  testWidgets('cột trái là màn mở đầu đứng yên, không có nút', (tester) async {
    await show(tester, const Size(1440, 900));
    for (final word in ['SỔ', 'GIAO', 'HÀNG', '© 2026 - kiotrandev']) {
      expect(find.descendant(of: brand, matching: find.text(word)), findsOneWidget);
    }
    expect(find.byKey(const Key('intro-bike')), findsOneWidget);
    expect(find.byKey(const Key('intro-start')), findsNothing);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('nền thương hiệu dùng gradient của màn mở đầu', (tester) async {
    await show(tester, const Size(1440, 900));
    final box = tester.widget<DecoratedBox>(
      find.descendant(of: brand, matching: find.byType(DecoratedBox)).first,
    );
    final gradient = (box.decoration as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors, [AppPalette.skyTop, AppPalette.skyBottom]);
  });

  testWidgets('màn hẹp xếp thương hiệu trên form', (tester) async {
    await show(tester, const Size(390, 844));
    expect(tester.getRect(brand).bottom, lessThanOrEqualTo(tester.getRect(find.byType(LoginForm)).top));
  });

  for (final (name, size) in [
    ('điện thoại nhỏ', const Size(320, 568)),
    ('điện thoại thường', const Size(390, 844)),
    ('máy tính', const Size(1440, 900)),
    ('cửa sổ thấp', const Size(1000, 480)),
  ]) {
    testWidgets('$name với chữ 1,5 lần không tràn', (tester) async {
      await show(tester, size, textScale: 1.5);
      expect(tester.takeException(), isNull);
      expect(find.byType(LoginForm), findsOneWidget);
    });
  }
}
