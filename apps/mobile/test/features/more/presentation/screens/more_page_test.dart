import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/more/presentation/screens/more_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../support/test_app.dart';

void main() {
  late FakeApi api;
  late SessionController session;

  Future<void> show(WidgetTester tester, {VoidCallback? onCheckConnection}) async {
    api = FakeApi();
    session = await testSession(api);
    await pumpScreen(tester, MorePage(controller: session, onCheckConnection: onCheckConnection ?? () {}));
  }

  testWidgets('hiện tên và số điện thoại của nhân viên', (tester) async {
    await show(tester);
    expect(find.text('Nhân Viên Mẫu'), findsOneWidget);
    expect(find.text('0900000002'), findsOneWidget);
  });

  testWidgets('mở được hồ sơ', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('more-profile')));
    await settle(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('mở được đổi mật khẩu', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('more-password')));
    await settle(tester);
    expect(find.byType(ChangePasswordScreen), findsOneWidget);
  });

  testWidgets('bấm kiểm tra kết nối gọi đúng hành động', (tester) async {
    var opened = false;
    await show(tester, onCheckConnection: () => opened = true);
    await tester.tap(find.byKey(const Key('more-connection')));
    expect(opened, isTrue);
  });

  testWidgets('đăng xuất kết thúc phiên', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('more-logout')));
    await settle(tester);
    expect(api.calls, contains('POST /auth/logout'));
    expect(session.status, SessionStatus.signedOut);
  });
}
