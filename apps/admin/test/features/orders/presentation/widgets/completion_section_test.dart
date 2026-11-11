import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/orders/data/order_models.dart';
import 'package:so_giao_hang_admin/features/orders/presentation/widgets/completion_section.dart';

/// Ảnh PNG 1×1 trong suốt để Image.memory giải mã được.
final _png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==');

Map<String, dynamic> completion({String method = 'CASH', int cash = 950000, String note = 'Khách trả thiếu 50.000đ'}) => {
  'id': 'c1',
  'completedAt': '2026-11-11T02:50:00.000Z',
  'method': method,
  'cashVnd': cash,
  'transferVnd': method == 'TRANSFER' ? 1000000 : 0,
  'note': note,
  'reconciliationId': null,
  'photos': [
    {'id': 'p1', 'kind': 'BEFORE', 'takenAt': '2026-11-11T02:30:00.000Z'},
    {'id': 'p2', 'kind': 'AFTER', 'takenAt': '2026-11-11T02:40:00.000Z'},
    {'id': 'p3', 'kind': 'OVERVIEW', 'takenAt': '2026-11-11T02:41:00.000Z'},
    if (method == 'TRANSFER') {'id': 'p4', 'kind': 'TRANSFER', 'takenAt': '2026-11-11T02:45:00.000Z'},
  ],
};

void main() {
  final loaded = <String>[];
  Future<Uint8List> load(String id) async {
    loaded.add(id);
    return Uint8List.fromList(_png);
  }

  Future<void> show(
    WidgetTester tester,
    OrderCompletionView view, {
    int due = 1000000,
    OrderWageView? wage,
    DateTime? shiftClosedAt,
    int? reconciliationNumber,
  }) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CompletionSection(
              completion: view,
              dueVnd: due,
              wage: wage,
              loadPhoto: load,
              shiftClosedAt: shiftClosedAt,
              reconciliationNumber: reconciliationNumber,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tiền mặt: giờ hoàn thành, còn phải thu, tiền mặt nhận, lý do lệch, ba ảnh có nhãn', (tester) async {
    loaded.clear();
    await show(tester, OrderCompletionView.fromJson(completion()));
    expect(find.byKey(const Key('completion-section')), findsOneWidget);
    expect(find.text('09:50 11/11/2026'), findsOneWidget);
    expect(find.text('Tiền mặt'), findsOneWidget);
    expect(find.text('1.000.000đ'), findsOneWidget);
    expect(find.text('950.000đ'), findsOneWidget);
    expect(find.text('Khách trả thiếu 50.000đ'), findsOneWidget);
    for (final label in ['Trước', 'Sau', 'Toàn cảnh']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(loaded, ['p1', 'p2', 'p3']);
  });

  testWidgets('chuyển khoản: có ảnh chuyển khoản và số tiền chuyển', (tester) async {
    loaded.clear();
    await show(tester, OrderCompletionView.fromJson(completion(method: 'TRANSFER', cash: 0, note: '')));
    expect(find.text('Chuyển khoản'), findsOneWidget);
    expect(find.text('Ảnh chuyển khoản'), findsOneWidget);
    expect(loaded, contains('p4'));
  });

  test('đọc đơn có bản hoàn thành', () {
    final view = OrderCompletionView.fromJson(completion());
    expect(view.method, 'CASH');
    expect(view.photos.map((photo) => photo.kind), ['BEFORE', 'AFTER', 'OVERVIEW']);
  });

  testWidgets('công giao: phí đơn, phí km, tổng, mức giá; thiếu km thì có nhãn', (tester) async {
    final wage = OrderWageView.fromJson({
      'firstOfDay': true,
      'meters': 18400,
      'missingKm': false,
      'orderFeeVnd': 120000,
      'kmFeeVnd': 17000,
      'totalVnd': 137000,
      'shiftId': null,
      'note': '',
      'rate': {'id': 'r1', 'firstOrderVnd': 120000, 'nextOrderVnd': 100000, 'freeMeters': 15000, 'perKmVnd': 5000, 'effectiveFrom': '2026-01-01'},
    });
    await show(tester, OrderCompletionView.fromJson(completion()), wage: wage);
    expect(find.text('120.000đ (đơn đầu trong ngày)'), findsOneWidget);
    expect(find.text('17.000đ (18,4 km)'), findsOneWidget);
    expect(find.text('137.000đ'), findsOneWidget);
    expect(find.text('Đơn đầu 120.000đ, đơn sau 100.000đ, miễn 15 km, 5.000đ/km, từ 01/01/2026'), findsOneWidget);
    expect(find.text('Thiếu km'), findsNothing);

    final missing = OrderWageView.fromJson({
      'firstOfDay': false,
      'meters': null,
      'missingKm': true,
      'orderFeeVnd': 100000,
      'kmFeeVnd': 0,
      'totalVnd': 100000,
      'shiftId': 's1',
      'note': 'Km hoặc đơn đầu đổi sau khi ca đã chốt; công giữ nguyên',
      'rate': {'id': 'r1', 'firstOrderVnd': 120000, 'nextOrderVnd': 100000, 'freeMeters': 15000, 'perKmVnd': 5000, 'effectiveFrom': '2026-01-01'},
    });
    await show(tester, OrderCompletionView.fromJson(completion()), wage: missing);
    expect(find.text('Thiếu km'), findsOneWidget);
    expect(find.text('Km hoặc đơn đầu đổi sau khi ca đã chốt; công giữ nguyên'), findsOneWidget);
  });

  testWidgets('ca và phiếu đối soát: chưa chốt ca, chờ đối soát; đã chốt và đã đối soát', (tester) async {
    final view = OrderCompletionView.fromJson(completion());
    await show(tester, view);
    expect(find.text('Nhân viên chưa chốt ca'), findsOneWidget);
    expect(find.text('Chờ đối soát'), findsOneWidget);
    await show(tester, view, shiftClosedAt: DateTime.utc(2026, 11, 11, 11, 5), reconciliationNumber: 12);
    expect(find.text('Đã chốt lúc 18:05 11/11/2026'), findsOneWidget);
    expect(find.text('Đã đối soát · phiếu số 12'), findsOneWidget);
  });
}
