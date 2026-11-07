import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/app/home_shell.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../support/test_app.dart';

void main() {
  useTestDatabase();

  testWidgets('có đủ ba tab và chuyển được', (tester) async {
    await pumpScreen(tester, HomeShell(session: await testSession()));
    expect(find.text('Giao Hàng'), findsOneWidget);
    expect(find.text('Thu Nhập'), findsOneWidget);
    expect(find.text('Khác'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tab-income')));
    await settle(tester);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1);
  });

  testWidgets('thanh tab không tràn với chữ 1,5 lần', (tester) async {
    await pumpScreen(tester, HomeShell(session: await testSession()), size: const Size(320, 568), textScale: 1.5);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tab Khác mở được kiểm tra kết nối', (tester) async {
    final shell = HomeShell(
      session: await testSession(),
      healthCheck: () async => const HealthResult(HealthState.connected, version: '0.1.0'),
    );
    await pumpScreen(tester, shell);
    await tester.tap(find.byKey(const Key('tab-more')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('more-connection')));
    await settle(tester);
    expect(find.text('Đã kết nối máy chủ'), findsOneWidget);
  });
}
