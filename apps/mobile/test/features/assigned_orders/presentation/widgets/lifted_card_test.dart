import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/lifted_card.dart';

void main() {
  late AnimationController animation;

  Future<void> show(WidgetTester tester, {bool reduceMotion = false}) async {
    animation = AnimationController(vsync: const TestVSync(), duration: const Duration(milliseconds: 200));
    addTearDown(animation.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Scaffold(
            body: Builder(
              builder: (context) => liftedCardDecorator(
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: SizedBox(key: Key('card'), height: 100, width: 300),
                ),
                0,
                animation,
              ),
            ),
          ),
        ),
      ),
    );
  }

  double scale(WidgetTester tester) => tester
      .widget<Transform>(find.ancestor(of: find.byKey(const Key('card')), matching: find.byType(Transform)).first)
      .transform
      .getMaxScaleOnAxis();

  BoxShadow shadow(WidgetTester tester) =>
      (tester.widget<DecoratedBox>(find.byKey(const Key('lifted-shadow'))).decoration as BoxDecoration).boxShadow!.single;

  testWidgets('đang nhấc lên: to dần tới 1,03 và bóng đậm dần; chưa nhấc thì như thẻ thường', (tester) async {
    await show(tester);
    expect(scale(tester), closeTo(1, 0.001));
    expect(shadow(tester).color.a, 0);
    animation.value = 1;
    await tester.pump();
    expect(scale(tester), closeTo(1.03, 0.001));
    expect(shadow(tester).color.a, greaterThan(0));
    expect(shadow(tester).blurRadius, greaterThan(0));
  });

  testWidgets('bóng không phủ khoảng cách 12 điểm dưới thẻ', (tester) async {
    await show(tester);
    final box = tester.getRect(find.byKey(const Key('lifted-shadow')));
    final card = tester.getRect(find.byKey(const Key('card')));
    expect(box.bottom, closeTo(card.bottom, 0.5));
  });

  testWidgets('giảm chuyển động: không phóng to, vẫn có bóng ngay', (tester) async {
    await show(tester, reduceMotion: true);
    animation.value = 0.2;
    await tester.pump();
    expect(scale(tester), closeTo(1, 0.001));
    expect(shadow(tester).color.a, greaterThan(0));
  });
}
