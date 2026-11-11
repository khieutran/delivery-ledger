import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/app/app_theme.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/late_level.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/delivery_card.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/flashing_card.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

final _order = CourierOrder.fromJson({
  'id': '7',
  'code': 'DH000007',
  'status': 'CONTACTED',
  'customerName': 'anh Bảo Hai',
  'address': '200 Ba Tháng Hai',
  'district': 'Quận 10',
  'ceremonyDate': '2026-11-11',
  'ceremonyTime': '09:10',
});

void main() {
  Future<void> show(WidgetTester tester, Widget child, {bool reduceMotion = false}) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }

  Color colorOf(WidgetTester tester) =>
      (tester.widget<DecoratedBox>(find.byKey(const Key('flash-background'))).decoration as BoxDecoration).color!;

  Widget flashing(LateKind kind, {Widget child = const SizedBox(height: 10)}) => FlashingCard(kind: kind, child: child);

  testWidgets('nền đổi giữa hai màu theo nhịp 0,6 giây rồi đảo chiều', (tester) async {
    await show(tester, flashing(LateKind.soon));
    expect(colorOf(tester), WarningColors.soon.from);
    await tester.pump(const Duration(milliseconds: 300));
    final middle = colorOf(tester);
    expect(middle, isNot(WarningColors.soon.from));
    expect(middle, isNot(WarningColors.soon.to));
    await tester.pump(const Duration(milliseconds: 300));
    expect(colorOf(tester), WarningColors.soon.to);
    await tester.pump(const Duration(milliseconds: 600));
    expect(colorOf(tester), WarningColors.soon.from);
  });

  testWidgets('trễ chớp màu đỏ', (tester) async {
    await show(tester, flashing(LateKind.late));
    await tester.pump(const Duration(milliseconds: 600));
    expect(colorOf(tester), WarningColors.late.to);
  });

  testWidgets('giảm chuyển động: đứng yên màu giữa, không hẹn khung hình', (tester) async {
    await show(tester, flashing(LateKind.late), reduceMotion: true);
    expect(colorOf(tester), WarningColors.late.still);
    await tester.pump(const Duration(milliseconds: 300));
    expect(colorOf(tester), WarningColors.late.still);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  DeliveryCard card(LateLevel late, {bool flashing = false}) => DeliveryCard(
    order: _order,
    index: 1,
    status: 'CONTACTED',
    late: late,
    flashing: flashing,
    primary: DeliveryPrimary.startSolid,
  );

  testWidgets('chớp chỉ vẽ lại nền: nội dung dựng một lần, nằm trong lớp vẽ riêng (specs/010 R3)', (tester) async {
    var builds = 0;
    await show(
      tester,
      flashing(
        LateKind.late,
        child: Builder(
          builder: (_) {
            builds++;
            return const SizedBox(key: Key('content'), height: 10);
          },
        ),
      ),
    );
    final first = colorOf(tester);
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(colorOf(tester), isNot(first));
    expect(builds, 1);
    expect(
      find.ancestor(
        of: find.byKey(const Key('content')),
        matching: find.descendant(of: find.byKey(const Key('flash-background')), matching: find.byType(RepaintBoundary)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('thẻ nằm trên nền chớp thì trong suốt để thấy nền; tự đứng một mình thì màu đứng yên', (tester) async {
    await show(tester, card(const LateLevel(LateKind.soon, 10), flashing: true));
    expect(tester.widget<Material>(find.byKey(const Key('delivery-card-7'))).color, Colors.transparent);
    await show(tester, card(const LateLevel(LateKind.soon, 10)));
    expect(tester.widget<Material>(find.byKey(const Key('delivery-card-7'))).color, WarningColors.soon.still);
  });

  testWidgets('dải gần trễ: nhãn bên trái, số phút còn lại bên phải; chữ thẻ màu mực', (tester) async {
    await show(tester, card(const LateLevel(LateKind.soon, 10)));
    final banner = find.byKey(const Key('late-banner-7'));
    expect(find.descendant(of: banner, matching: find.text('Gần trễ')), findsOneWidget);
    expect(find.descendant(of: banner, matching: find.text('Còn 10 phút')), findsOneWidget);
    expect(
      tester.getCenter(find.text('Gần trễ')).dx,
      lessThan(tester.getCenter(find.text('Còn 10 phút')).dx),
    );
    expect(tester.widget<Material>(find.byKey(const Key('delivery-card-7'))).color, WarningColors.soon.still);
    expect(tester.widget<Text>(find.text('anh Bảo Hai')).style!.color, AppPalette.ink);
  });

  testWidgets('dải trễ: Trễ giờ và số phút trễ', (tester) async {
    await show(tester, card(const LateLevel(LateKind.late, 10)));
    expect(find.text('Trễ giờ'), findsOneWidget);
    expect(find.text('Trễ 10 phút'), findsOneWidget);
    expect(tester.widget<Material>(find.byKey(const Key('delivery-card-7'))).color, WarningColors.late.still);
  });

  testWidgets('không cảnh báo thì không có dải', (tester) async {
    await show(tester, card(LateLevel.none));
    expect(find.byKey(const Key('late-banner-7')), findsNothing);
    expect(tester.widget<Material>(find.byKey(const Key('delivery-card-7'))).color, OrderStatusStyle.pending.background);
  });
}
