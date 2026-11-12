import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/orders/data/order_models.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/widgets/order_history.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/widgets/order_labels.dart';

void main() {
  testWidgets('đơn Hoàn thành có con dấu "Xong" với nhãn đọc màn hình "Hoàn thành"', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: OrderStatusChip(status: 'COMPLETED'))));
    expect(find.text('Xong'), findsOneWidget);
    expect(find.bySemanticsLabel('Hoàn thành'), findsOneWidget);
    handle.dispose();
  });

  test('lịch sử đơn có dòng hoàn thành, đổi công và đối soát', () {
    OrderEvent event(String type) => OrderEvent.fromJson({
      'id': type,
      'type': type,
      'createdAt': '2026-11-11T02:00:00.000Z',
      'recordedAt': '2026-11-11T02:00:00.000Z',
      'actor': {'id': 'c1', 'fullName': 'Lê Thị Lan'},
    });
    expect(OrderHistory.describe(event('COMPLETED')), 'Lê Thị Lan hoàn thành đơn');
    expect(OrderHistory.describe(event('WAGE_CHANGED')), 'Lê Thị Lan · công giao được tính lại');
    expect(OrderHistory.describe(event('RECONCILED')), 'Lê Thị Lan đối soát đơn');
  });
}
