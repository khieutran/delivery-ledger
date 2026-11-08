import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/app/admin_shell.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  var logouts = 0;

  Future<void> show(
    WidgetTester tester, {
    Size size = const Size(1280, 800),
    HealthState state = HealthState.connected,
    double textScale = 1,
  }) async {
    logouts = 0;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: AdminShell(
              userName: 'Quản Lý Mẫu',
              check: () async => HealthResult(state, version: '0.1.0'),
              profile: (_) => const Text('trang hồ sơ'),
              onLogout: () => logouts++,
              sections: [
                AdminSection(
                  label: 'Đơn hàng',
                  icon: Icons.receipt_long_outlined,
                  builder: (_) => const Text('trang đơn'),
                ),
                AdminSection(label: 'Bảng giá', icon: Icons.sell_outlined, builder: (_) => const Text('trang giá')),
                AdminSection(
                  label: 'Nhân viên',
                  icon: Icons.badge_outlined,
                  builder: (_) => const Text('trang nhân viên'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('mở mục đầu tiên và chuyển được giữa ba mục', (tester) async {
    await show(tester);
    expect(find.text('trang đơn'), findsOneWidget);
    await tester.tap(find.text('Bảng giá'));
    await tester.pump();
    expect(find.text('trang giá'), findsOneWidget);
    await tester.tap(find.text('Nhân viên'));
    await tester.pump();
    expect(find.text('trang nhân viên'), findsOneWidget);
  });

  testWidgets('hiện tên quản lý, mở hồ sơ và đăng xuất được', (tester) async {
    await show(tester);
    expect(find.text('Quản Lý Mẫu'), findsOneWidget);
    await tester.tap(find.byTooltip('Hồ sơ'));
    await tester.pump();
    expect(find.text('trang hồ sơ'), findsOneWidget);
    expect(find.text('trang đơn'), findsNothing);
    await tester.tap(find.text('Đơn hàng'));
    await tester.pump();
    expect(find.text('trang đơn'), findsOneWidget);
    await tester.tap(find.byTooltip('Đăng xuất'));
    expect(logouts, 1);
  });

  testWidgets('hiện trạng thái kết nối máy chủ', (tester) async {
    await show(tester);
    expect(find.text('Đã kết nối'), findsOneWidget);
    await show(tester, state: HealthState.disconnected);
    expect(find.text('Mất kết nối'), findsOneWidget);
  });

  testWidgets('màn hẹp chuyển thanh điều hướng xuống dưới, không tràn', (tester) async {
    await show(tester, size: const Size(390, 844), textScale: 1.5);
    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationBar), findsOneWidget);
    await tester.tap(find.text('Nhân viên'));
    await tester.pump();
    expect(find.text('trang nhân viên'), findsOneWidget);
  });

  testWidgets('màn rộng với chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(1024, 768), textScale: 1.5);
    expect(tester.takeException(), isNull);
  });
}
