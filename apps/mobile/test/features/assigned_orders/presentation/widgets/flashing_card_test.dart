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

  Color colorOf(WidgetTester tester) => tester.widget<ColoredBox>(find.byKey(const Key('box'))).color;

  Widget flashing(LateKind kind) =>
      FlashingCard(kind: kind, builder: (color) => ColoredBox(key: const Key('box'), color: color, child: const SizedBox(height: 10)));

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

  DeliveryCard card(LateLevel late, {Color? flash}) => DeliveryCard(
    order: _order,
    index: 1,
    status: 'CONTACTED',
    late: late,
    flashColor: flash,
    primary: DeliveryPrimary.startSolid,
  );

  testWidgets('dải gần trễ: nhãn bên trái, số phút còn lại bên phải; chữ thẻ màu mực', (tester) async {
    await show(tester, card(const LateLevel(LateKind.soon, 10), flash: WarningColors.soon.to));
    final banner = find.byKey(const Key('late-banner-7'));
    expect(find.descendant(of: banner, matching: find.text('Gần trễ')), findsOneWidget);
    expect(find.descendant(of: banner, matching: find.text('Còn 10 phút')), findsOneWidget);
    expect(
      tester.getCenter(find.text('Gần trễ')).dx,
      lessThan(tester.getCenter(find.text('Còn 10 phút')).dx),
    );
    expect(tester.widget<Material>(find.byKey(const Key('delivery-card-7'))).color, WarningColors.soon.to);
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
