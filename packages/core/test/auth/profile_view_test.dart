import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  Widget host(String role, {VoidCallback? onChangePassword, VoidCallback? onLogout}) {
    return MaterialApp(
      home: Scaffold(
        body: ProfileView(
          user: AuthUser(
            id: 'u1',
            fullName: 'Nhân Viên Mẫu',
            phone: '0900000002',
            role: role,
            mustChangePassword: false,
          ),
          onChangePassword: onChangePassword ?? () {},
          onLogout: onLogout ?? () {},
        ),
      ),
    );
  }

  testWidgets('hiện họ tên, số điện thoại và vai trò', (tester) async {
    await tester.pumpWidget(host('COURIER'));
    expect(find.text('Nhân Viên Mẫu'), findsOneWidget);
    expect(find.text('0900000002'), findsOneWidget);
    expect(find.text('Nhân viên giao'), findsOneWidget);
  });

  testWidgets('vai trò quản lý hiện đúng tên', (tester) async {
    await tester.pumpWidget(host('ADMIN'));
    expect(find.text('Quản lý'), findsOneWidget);
  });

  testWidgets('gọi đúng hành động', (tester) async {
    var changed = 0;
    var loggedOut = 0;
    await tester.pumpWidget(host('COURIER', onChangePassword: () => changed++, onLogout: () => loggedOut++));
    await tester.tap(find.text('Đổi mật khẩu'));
    await tester.tap(find.text('Đăng xuất'));
    expect(changed, 1);
    expect(loggedOut, 1);
  });
}
