import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/appear_once.dart';

void main() {
  Future<void> show(WidgetTester tester, {required bool animate, bool reduceMotion = false}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Scaffold(
            body: Column(
              children: [
                AppearOnce(animate: animate, child: const SizedBox(key: Key('card'), height: 100, width: 200)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double height(WidgetTester tester) => tester.getSize(find.byType(AppearOnce)).height;
  final fade = find.descendant(of: find.byType(AppearOnce), matching: find.byType(FadeTransition));
  double opacity(WidgetTester tester) => tester.widget<FadeTransition>(fade).opacity.value;

  testWidgets('không phải thẻ mới thì hiện ngay đủ chiều cao', (tester) async {
    await show(tester, animate: false);
    expect(height(tester), 100);
    expect(fade, findsNothing);
  });

  testWidgets('thẻ mới: từ trong suốt, cao 0, sau 200 ms hiện đủ', (tester) async {
    await show(tester, animate: true);
    expect(height(tester), 0);
    expect(opacity(tester), 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(height(tester), inExclusiveRange(0, 100));
    await tester.pump(const Duration(milliseconds: 120));
    expect(height(tester), 100);
    expect(opacity(tester), 1);
  });

  testWidgets('giảm chuyển động: thẻ mới hiện ngay', (tester) async {
    await show(tester, animate: true, reduceMotion: true);
    expect(height(tester), 100);
  });
}
