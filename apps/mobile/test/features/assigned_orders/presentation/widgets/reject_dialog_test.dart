import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/reject_dialog.dart';

void main() {
  String? reason;

  Future<void> open(WidgetTester tester) async {
    reason = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () async => reason = await showRejectDialog(context, orderCode: 'DH000017'),
                child: const Text('mở'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
  }

  testWidgets('bắt buộc gõ lý do ít nhất 3 ký tự mới gửi được', (tester) async {
    await open(tester);
    expect(find.text('Trả đơn DH000017 về quản lý?'), findsOneWidget);
    final send = find.byKey(const Key('reject-confirm'));
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('reject-reason')), ' ab ');
    await tester.pump();
    expect(tester.widget<FilledButton>(send).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('reject-reason')), '  Trùng giờ đơn chị Lan  ');
    await tester.pump();
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(reason, 'Trùng giờ đơn chị Lan');
  });

  testWidgets('bấm Hủy thì không trả đơn', (tester) async {
    await open(tester);
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(reason, isNull);
  });

  testWidgets('giới hạn 500 ký tự', (tester) async {
    await open(tester);
    final field = tester.widget<TextField>(find.byKey(const Key('reject-reason')));
    expect(field.maxLength, 500);
  });
}
