import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/app/app_theme.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/delivery_card.dart';

CourierOrder order({String time = '09:10'}) => CourierOrder.fromJson({
  'id': '7',
  'code': 'DH000007',
  'status': 'CONTACTED',
  'customerName': 'anh Bảo Hai',
  'phones': ['0900000142'],
  'address': '200 Ba Tháng Hai',
  'district': 'Quận 10',
  'ceremonyDate': '2026-11-11',
  'ceremonyTime': time,
  'packageName': 'Gói Xe',
});

final _start = DateTime.utc(2026, 11, 11, 1, 41); // 08:41 giờ Việt Nam
final _arrived = DateTime.utc(2026, 11, 11, 2, 25); // 09:25
final _completed = DateTime.utc(2026, 11, 11, 2, 50); // 09:50

void main() {
  final taps = <String>[];

  Future<void> show(
    WidgetTester tester,
    DeliveryCard card, {
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
          child: Scaffold(body: SingleChildScrollView(child: card)),
        ),
      ),
    );
  }

  DeliveryCard card({
    String status = 'CONTACTED',
    DeliveryPrimary primary = DeliveryPrimary.startSolid,
    String time = '09:10',
    bool unsynced = false,
    int? index = 2,
    String? dayNote,
    DateTime? completedAt,
    int? wageVnd,
  }) => DeliveryCard(
    order: order(time: time),
    index: index,
    dayNote: dayNote,
    status: status,
    startedAt: _start,
    arrivedAt: _arrived,
    completedAt: completedAt,
    wageVnd: wageVnd,
    meters: 3100,
    unsynced: unsynced,
    primary: primary,
    onTap: () => taps.add('tap'),
    onCall: () => taps.add('call'),
    onDirections: () => taps.add('maps'),
    onPrimary: () => taps.add('primary'),
  );

  setUp(taps.clear);

  Color background(WidgetTester tester) =>
      (tester.widget<Material>(find.byKey(const Key('delivery-card-7'))).color)!;

  testWidgets('chờ giao: thông tin, giờ có mặt góc phải, trạng thái, ba nút; không còn dòng Từ và nút sắp xếp', (
    tester,
  ) async {
    await show(tester, card());
    expect(find.text('2'), findsOneWidget);
    expect(find.text('anh Bảo Hai'), findsOneWidget);
    expect(find.text('DH000007 · Gói Xe'), findsOneWidget);
    expect(find.text('200 Ba Tháng Hai, Quận 10'), findsOneWidget);
    expect(find.text('09:10'), findsOneWidget);
    expect(find.text('giờ có mặt'), findsOneWidget);
    expect(find.text('Chờ giao'), findsOneWidget);
    expect(background(tester), OrderStatusStyle.pending.background);
    expect(find.byKey(const Key('run-call-7')), findsOneWidget);
    expect(find.byKey(const Key('run-maps-7')), findsOneWidget);
    expect(tester.widget(find.byKey(const Key('run-start-7'))), isA<FilledButton>());
    expect(find.textContaining('Từ '), findsNothing);
    expect(find.byIcon(Icons.drag_indicator), findsNothing);
    expect(find.byIcon(Icons.keyboard_arrow_up), findsNothing);

    await tester.tap(find.byKey(const Key('run-call-7')));
    await tester.tap(find.byKey(const Key('run-maps-7')));
    await tester.tap(find.byKey(const Key('run-start-7')));
    await tester.tap(find.text('anh Bảo Hai'));
    expect(taps, ['call', 'maps', 'primary', 'tap']);
  });

  testWidgets('Xuất phát chỉ có viền ở các đơn sau', (tester) async {
    await show(tester, card(primary: DeliveryPrimary.startOutline));
    expect(tester.widget(find.byKey(const Key('run-start-7'))), isA<OutlinedButton>());
  });

  testWidgets('đang giao: màu đang giao, giờ xuất phát, nút Tới nơi', (tester) async {
    await show(tester, card(status: 'ON_THE_WAY', primary: DeliveryPrimary.arrive));
    expect(background(tester), OrderStatusStyle.shipping.background);
    expect(find.text('Đang giao · xuất phát 08:41'), findsOneWidget);
    expect(find.byKey(const Key('run-arrive-7')), findsOneWidget);
    expect(find.byKey(const Key('run-start-7')), findsNothing);
  });

  testWidgets('đã tới (Phase 6): màu đang giao, dòng Đã tới giờ và km, nút Ảnh báo cáo hoặc Hoàn thành đơn', (tester) async {
    await show(tester, card(status: 'ARRIVED', primary: DeliveryPrimary.report));
    expect(background(tester), OrderStatusStyle.shipping.background);
    expect(find.text('Đã tới 09:25 · 3,1 km'), findsOneWidget);
    expect(find.byKey(const Key('run-call-7')), findsOneWidget);
    expect(find.byKey(const Key('primary-report-7')), findsOneWidget);
    expect(find.text('Ảnh báo cáo'), findsOneWidget);
    await show(tester, card(status: 'ARRIVED', primary: DeliveryPrimary.complete));
    expect(find.byKey(const Key('primary-complete-7')), findsOneWidget);
    expect(find.text('Hoàn thành đơn'), findsOneWidget);
  });

  testWidgets('hoàn thành: màu đậm, nhãn Hoàn thành giờ và công máy chủ tính, không có hàng nút', (tester) async {
    await show(tester, card(status: 'COMPLETED', primary: DeliveryPrimary.none, completedAt: _completed, wageVnd: 137000));
    expect(background(tester), OrderStatusStyle.done.background);
    expect(find.text('Hoàn thành 09:50 · công 137.000đ'), findsOneWidget);
    expect(find.byKey(const Key('done-tag-7')), findsOneWidget);
    expect(find.byKey(const Key('run-call-7')), findsNothing);
    expect(find.byKey(const Key('run-maps-7')), findsNothing);
  });

  testWidgets('hoàn thành chưa gửi: công tính sau khi gửi (app không tự tính tiền)', (tester) async {
    await show(tester, card(status: 'COMPLETED', primary: DeliveryPrimary.none, completedAt: _completed, unsynced: true));
    expect(find.text('Hoàn thành 09:50 · công tính sau khi gửi'), findsOneWidget);
  });

  testWidgets('màn Xem tuyến: không có nút chính, vẫn Gọi và Chỉ đường', (tester) async {
    await show(tester, card(primary: DeliveryPrimary.none));
    expect(find.byKey(const Key('run-call-7')), findsOneWidget);
    expect(find.byKey(const Key('run-start-7')), findsNothing);
  });

  testWidgets('không có giờ hẹn, chưa đồng bộ, đơn quá hạn từ hôm trước', (tester) async {
    await show(tester, card(time: '', unsynced: true, index: null, dayNote: 'Hẹn 10/11'));
    expect(find.text('Chưa hẹn giờ'), findsOneWidget);
    expect(find.text('Chưa đồng bộ'), findsOneWidget);
    expect(find.text('Hẹn 10/11'), findsOneWidget);
    expect(find.text('2'), findsNothing);
  });

  testWidgets('màn 320 điểm chữ 1,5 lần không tràn; Chỉ đường thu còn icon vẫn có nhãn', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final status in ['CONTACTED', 'ON_THE_WAY', 'ARRIVED', 'COMPLETED']) {
      await show(
        tester,
        card(
          status: status,
          primary: switch (status) {
            'CONTACTED' => DeliveryPrimary.startSolid,
            'ON_THE_WAY' => DeliveryPrimary.arrive,
            'ARRIVED' => DeliveryPrimary.complete,
            _ => DeliveryPrimary.none,
          },
        ),
        size: const Size(320, 700),
        scale: 1.5,
      );
      expect(tester.takeException(), isNull, reason: status);
    }
    await show(tester, card(), size: const Size(320, 700), scale: 1.5);
    expect(find.bySemanticsLabel('Chỉ đường'), findsOneWidget);
    expect(find.bySemanticsLabel('Gọi khách'), findsOneWidget);
    semantics.dispose();
  });
}
