import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/minute_ticker.dart';

void main() {
  testWidgets('báo lần đầu ở đầu phút kế tiếp rồi mỗi 60 giây, dispose thì dừng', (tester) async {
    var ticks = 0;
    final ticker = MinuteTicker(onTick: () => ticks++, now: () => DateTime.utc(2026, 11, 11, 2, 0, 45))..start();

    await tester.pump(const Duration(seconds: 14));
    expect(ticks, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(ticks, 1);
    await tester.pump(const Duration(seconds: 60));
    expect(ticks, 2);
    await tester.pump(const Duration(seconds: 120));
    expect(ticks, 4);

    ticker.dispose();
    await tester.pump(const Duration(minutes: 5));
    expect(ticks, 4);
  });

  testWidgets('đúng đầu phút thì đợi trọn phút sau', (tester) async {
    var ticks = 0;
    final ticker = MinuteTicker(onTick: () => ticks++, now: () => DateTime.utc(2026, 11, 11, 2))..start();
    await tester.pump(const Duration(seconds: 59));
    expect(ticks, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(ticks, 1);
    ticker.dispose();
  });
}
