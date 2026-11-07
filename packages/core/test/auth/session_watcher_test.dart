import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

void main() {
  late int refreshes;

  Widget host() => SessionWatcher(
        onRefresh: () async => refreshes++,
        child: const SizedBox(),
      );

  setUp(() => refreshes = 0);

  testWidgets('kiểm tra lại mỗi 60 giây', (tester) async {
    await tester.pumpWidget(host());
    expect(refreshes, 0);
    await tester.pump(const Duration(seconds: 59));
    expect(refreshes, 0);
    await tester.pump(const Duration(seconds: 1));
    expect(refreshes, 1);
    await tester.pump(const Duration(seconds: 60));
    expect(refreshes, 2);
  });

  testWidgets('kiểm tra ngay khi quay lại app', (tester) async {
    await tester.pumpWidget(host());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(refreshes, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(refreshes, 1);
  });

  testWidgets('dừng khi bị hủy', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 120));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(refreshes, 0);
  });
}
