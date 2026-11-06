import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:so_giao_hang/presentation/screens/splash_screen.dart';

void main() {
  testWidgets('Splash hiện tên app rồi chuyển màn hình', (tester) async {
    var completed = false;
    await tester.pumpWidget(
      MaterialApp(home: SplashScreen(onComplete: () => completed = true)),
    );

    expect(find.text('SỔ'), findsOneWidget);
    expect(find.text('GIAO'), findsOneWidget);
    expect(find.text('HÀNG'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    expect(completed, isTrue);
  });
}
