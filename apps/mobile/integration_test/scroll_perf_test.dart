// Đo độ mượt khi vuốt danh sách đơn trên máy thật (specs/010-ui-polish, research R8).
// Chạy bằng `make perf`; không nằm trong `make check`. Số điện thoại và mật khẩu tài khoản thử truyền qua
// --dart-define lúc chạy, không ghi vào code.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:so_giao_hang/main.dart' as app;

const _phone = String.fromEnvironment('PERF_PHONE');
const _password = String.fromEnvironment('PERF_PASSWORD');

/// Bơm khung hình trong [duration] mà không chờ hết hoạt ảnh (thẻ chớp chạy mãi).
Future<void> _run(WidgetTester tester, Duration duration) async {
  final watch = Stopwatch()..start();
  while (watch.elapsed < duration) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _waitFor(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 30)}) async {
  final watch = Stopwatch()..start();
  while (finder.evaluate().isEmpty) {
    if (watch.elapsed > timeout) {
      final texts = find.byType(Text).evaluate().map((element) => (element.widget as Text).data).whereType<String>();
      throw TestFailure('Không thấy $finder sau ${timeout.inSeconds} giây. Màn đang có: ${texts.take(20).join(' | ')}');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Vuốt nhanh lên rồi xuống liên tục trong 10 giây.
Future<void> _scroll(WidgetTester tester, Finder list) async {
  final watch = Stopwatch()..start();
  var up = true;
  var count = 0;
  while (watch.elapsed < const Duration(seconds: 10)) {
    await tester.fling(list, Offset(0, up ? -500 : 500), 2500);
    await _run(tester, const Duration(milliseconds: 700));
    if (++count % 3 == 0) up = !up;
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('vuốt hai tab danh sách đơn', (tester) async {
    expect(_phone.isNotEmpty && _password.isNotEmpty, isTrue, reason: 'Thiếu PERF_PHONE hoặc PERF_PASSWORD');
    await app.main();
    final start = find.byKey(const Key('intro-start'));
    final delivery = find.byKey(const Key('tab-delivery'));
    final watch = Stopwatch()..start();
    while (start.hitTestable().evaluate().isEmpty && delivery.evaluate().isEmpty) {
      if (watch.elapsed > const Duration(seconds: 20)) throw TestFailure('App không mở được màn đăng nhập');
      await tester.pump(const Duration(milliseconds: 100));
    }
    if (delivery.evaluate().isEmpty) {
      // Gõ chữ qua bàn phím giả của test thay cho bàn phím thật của máy.
      tester.testTextInput.register();
      await tester.tap(start);
      await _run(tester, const Duration(milliseconds: 600));
      await tester.enterText(find.byKey(const Key('login-phone')), _phone);
      await tester.enterText(find.byKey(const Key('login-password')), _password);
      await tester.tap(find.byKey(const Key('login-submit')));
    }
    await _waitFor(tester, delivery);
    await _waitFor(tester, find.textContaining('giờ có mặt'));
    await _run(tester, const Duration(seconds: 3));

    await binding.watchPerformance(
      () => _scroll(tester, find.byType(Scrollable).first),
      reportKey: 'tab_dang_giao',
    );

    await tester.tap(find.byKey(const Key('tab-pending')));
    await _run(tester, const Duration(seconds: 2));
    await binding.watchPerformance(
      () => _scroll(tester, find.byType(Scrollable).first),
      reportKey: 'tab_cho_lien_he',
    );
  });
}
