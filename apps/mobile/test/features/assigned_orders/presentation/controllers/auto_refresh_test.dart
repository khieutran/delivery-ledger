import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/auto_refresh.dart';

void main() {
  late int loads;
  late bool online;
  late bool busy;
  late AutoRefresh auto;

  setUp(() {
    loads = 0;
    online = true;
    busy = false;
  });

  AutoRefresh build() => auto = AutoRefresh(
    load: () async {
      loads++;
      return online;
    },
    busy: () => busy,
  );

  testWidgets('có mạng thì tải lại mỗi 2 phút', (tester) async {
    build().start();
    await tester.pump(const Duration(seconds: 119));
    expect(loads, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(loads, 1);
    await tester.pump(const Duration(minutes: 2));
    expect(loads, 2);
    auto.dispose();
  });

  testWidgets('mất mạng thì thử lại mỗi 10 giây, có mạng lại thì về 2 phút', (tester) async {
    build().start();
    online = false;
    await tester.pump(const Duration(minutes: 2));
    expect(loads, 1);
    await tester.pump(const Duration(seconds: 10));
    expect(loads, 2);
    online = true;
    await tester.pump(const Duration(seconds: 10));
    expect(loads, 3);
    await tester.pump(const Duration(seconds: 10));
    expect(loads, 3);
    auto.dispose();
  });

  testWidgets('báo lần tải ngoài (kéo để làm mới) thì hẹn lại theo kết quả đó', (tester) async {
    build().start();
    auto.loaded(ok: false);
    await tester.pump(const Duration(seconds: 10));
    expect(loads, 1);
    auto.dispose();
  });

  testWidgets('app ở nền thì không tải; trở lại thì tải ngay', (tester) async {
    build().start();
    auto.pause();
    await tester.pump(const Duration(minutes: 10));
    expect(loads, 0);
    auto.resume();
    await tester.pump();
    expect(loads, 1);
    auto.dispose();
  });

  testWidgets('đang kéo thẻ thì hoãn tới khi thả', (tester) async {
    build().start();
    busy = true;
    await tester.pump(const Duration(minutes: 2));
    expect(loads, 0);
    await tester.pump(const Duration(seconds: 5));
    expect(loads, 0);
    busy = false;
    await tester.pump(const Duration(seconds: 1));
    expect(loads, 1);
    auto.dispose();
  });
}
