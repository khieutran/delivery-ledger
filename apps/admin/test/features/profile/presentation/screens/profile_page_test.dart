import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/profile/presentation/screens/profile_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

const user = AuthUser(id: 'u1', fullName: 'Quản Lý Mẫu', phone: '0900000001', role: 'ADMIN', mustChangePassword: false);

void main() {
  late int changes;
  late int logouts;

  Future<void> show(WidgetTester tester, {Size size = const Size(1280, 900), double textScale = 1}) async {
    changes = 0;
    logouts = 0;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: Scaffold(
              body: ProfilePage(user: user, onChangePassword: () => changes++, onLogout: () => logouts++),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('hiện họ tên, số điện thoại, vai trò dưới tiêu đề Hồ sơ', (tester) async {
    await show(tester);
    expect(find.text('Hồ sơ'), findsOneWidget);
    expect(find.text('Quản Lý Mẫu'), findsOneWidget);
    expect(find.text('0900000001'), findsOneWidget);
    expect(find.text('Quản lý'), findsOneWidget);
  });

  testWidgets('giá trị to hơn nhãn', (tester) async {
    await show(tester);
    final label = tester.widget<Text>(find.text('HỌ TÊN'));
    final value = tester.widget<Text>(find.text('Quản Lý Mẫu'));
    expect(value.style!.fontSize!, greaterThan(label.style!.fontSize!));
  });

  testWidgets('thẻ hồ sơ không kéo hết màn rộng', (tester) async {
    await show(tester, size: const Size(1600, 900));
    expect(tester.getSize(find.byKey(const Key('profile-card'))).width, lessThanOrEqualTo(600));
  });

  testWidgets('bấm Đổi mật khẩu và Đăng xuất gọi đúng việc', (tester) async {
    await show(tester);
    await tester.tap(find.text('Đổi mật khẩu'));
    await tester.tap(find.text('Đăng xuất'));
    expect(changes, 1);
    expect(logouts, 1);
  });

  testWidgets('màn hẹp và chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(390, 844), textScale: 1.5);
    expect(tester.takeException(), isNull);
  });
}
