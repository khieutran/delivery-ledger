import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/connection/presentation/screens/connection_check_screen.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  testWidgets('hiện trạng thái kết nối và phiên bản máy chủ', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ConnectionCheckScreen(check: () async => const HealthResult(HealthState.connected, version: '0.1.0')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Đã kết nối máy chủ'), findsOneWidget);
    expect(find.text('Phiên bản: 0.1.0'), findsOneWidget);
  });
}
