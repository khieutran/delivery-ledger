import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/shared/widgets/smooth_wheel.dart';

void main() {
  late SmoothWheelController controller;

  Future<void> show(WidgetTester tester) async {
    controller = SmoothWheelController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: ListView.builder(
          controller: controller,
          itemCount: 100,
          itemBuilder: (context, index) => SizedBox(height: 50, child: Text('dòng $index')),
        ),
      ),
    );
  }

  Future<void> wheel(WidgetTester tester, double dy) async {
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    pointer.hover(const Offset(200, 300));
    await tester.sendEventToBinding(pointer.scroll(Offset(0, dy)));
  }

  testWidgets('nấc bánh xe chuột trượt êm tới đích chứ không nhảy ngay', (tester) async {
    await show(tester);
    await wheel(tester, 100);
    await tester.pump();
    expect(controller.offset, lessThan(100));
    await tester.pump(const Duration(milliseconds: 60));
    expect(controller.offset, greaterThan(0));
    await tester.pumpAndSettle();
    expect(controller.offset, 100);
  });

  testWidgets('nhiều nấc liên tiếp cộng dồn đích, không mất nấc nào', (tester) async {
    await show(tester);
    await wheel(tester, 100);
    await tester.pump(const Duration(milliseconds: 40));
    await wheel(tester, 100);
    await tester.pump(const Duration(milliseconds: 40));
    await wheel(tester, 100);
    await tester.pumpAndSettle();
    expect(controller.offset, 300);
    await wheel(tester, -100);
    await tester.pumpAndSettle();
    expect(controller.offset, 200);
  });

  testWidgets('nhịp nhỏ của touchpad đi ngay như cũ; không vượt quá đầu hay cuối danh sách', (tester) async {
    await show(tester);
    await wheel(tester, 8);
    await tester.pump();
    expect(controller.offset, 8);
    await wheel(tester, -400);
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
    await wheel(tester, 100000);
    await tester.pumpAndSettle();
    expect(controller.offset, controller.position.maxScrollExtent);
  });
}
