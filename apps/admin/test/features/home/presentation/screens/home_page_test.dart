import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/home/presentation/screens/home_page.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  testWidgets('trang chủ hiện tên hệ thống và trạng thái kết nối', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          check: () async => const HealthResult(HealthState.connected, version: '0.1.0'),
          userName: 'Quản Lý Mẫu',
          onStaff: () {},
          onProfile: () {},
          onLogout: () {},
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Sổ Giao Hàng'), findsOneWidget);
    expect(find.byType(ConnectionStatusView), findsOneWidget);
    expect(find.text('Đã kết nối máy chủ'), findsOneWidget);
  });
}
