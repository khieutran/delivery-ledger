import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang/features/connection/presentation/screens/connection_check_screen.dart';
import 'package:so_giao_hang/presentation/screens/delivery/delivery_screen_v2.dart';
import 'package:so_giao_hang/presentation/screens/delivery/delivery_viewmodel.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  testWidgets('mở được màn hình kiểm tra kết nối từ màn hình giao hàng', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => DeliveryViewModel(),
        child: MaterialApp(
          home: DeliveryScreenV2(
            healthCheck: () async =>
                const HealthResult(HealthState.connected, version: '0.1.0'),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Kiểm tra kết nối'));
    await tester.pumpAndSettle();

    expect(find.byType(ConnectionCheckScreen), findsOneWidget);
    expect(find.text('Đã kết nối máy chủ'), findsOneWidget);
    expect(find.text('Phiên bản: 0.1.0'), findsOneWidget);
  });
}
