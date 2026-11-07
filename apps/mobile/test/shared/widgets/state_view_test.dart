import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/shared/widgets/state_view.dart';

void main() {
  Future<void> show(WidgetTester tester, Widget child) {
    return tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  }

  testWidgets('trạng thái trống hiện lời nhắn và nút hành động', (tester) async {
    var tapped = false;
    await show(
      tester,
      StateView.empty(
        icon: Icons.inbox_outlined,
        title: 'Trống',
        message: 'Chưa có gì',
        actionLabel: 'Thêm',
        onAction: () => tapped = true,
      ),
    );
    await tester.tap(find.text('Thêm'));
    expect(tapped, isTrue);
    expect(find.text('Chưa có gì'), findsOneWidget);
  });

  testWidgets('trạng thái lỗi có nút thử lại', (tester) async {
    var retried = false;
    await show(tester, StateView.error(message: 'Hỏng', onRetry: () => retried = true));
    await tester.tap(find.text('Thử lại'));
    expect(retried, isTrue);
  });

  testWidgets('đang tải có vòng quay', (tester) async {
    await show(tester, const StateView.loading());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
