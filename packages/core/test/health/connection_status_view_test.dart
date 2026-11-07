import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

Widget host(Future<HealthResult> Function() check) {
  return MaterialApp(home: Scaffold(body: ConnectionStatusView(check: check)));
}

void main() {
  testWidgets('hiện đang kiểm tra khi chưa có kết quả', (tester) async {
    final pending = Completer<HealthResult>();
    await tester.pumpWidget(host(() => pending.future));
    expect(find.text('Đang kiểm tra kết nối...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('đã kết nối thì hiện phiên bản và không có nút thử lại', (tester) async {
    await tester.pumpWidget(
      host(() async => const HealthResult(HealthState.connected, version: '0.1.0')),
    );
    await tester.pump();
    expect(find.text('Đã kết nối máy chủ'), findsOneWidget);
    expect(find.text('Phiên bản: 0.1.0'), findsOneWidget);
    expect(find.text('Thử lại'), findsNothing);
  });

  testWidgets('backend không khỏe thì báo sự cố và có nút thử lại', (tester) async {
    await tester.pumpWidget(
      host(() async => const HealthResult(HealthState.unhealthy, version: '0.1.0')),
    );
    await tester.pump();
    expect(find.text('Máy chủ đang gặp sự cố'), findsOneWidget);
    expect(find.text('Phiên bản: 0.1.0'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('mất kết nối thì báo tiếng Việt, bấm thử lại gọi kiểm tra lần nữa', (tester) async {
    var calls = 0;
    await tester.pumpWidget(host(() async {
      calls++;
      return calls == 1
          ? const HealthResult(HealthState.disconnected)
          : const HealthResult(HealthState.connected, version: '0.1.0');
    }));
    await tester.pump();
    expect(find.text('Mất kết nối tới máy chủ'), findsOneWidget);

    await tester.tap(find.text('Thử lại'));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
    expect(find.text('Đã kết nối máy chủ'), findsOneWidget);
  });

  testWidgets('bị đóng khi đang kiểm tra thì không lỗi', (tester) async {
    final pending = Completer<HealthResult>();
    await tester.pumpWidget(host(() => pending.future));
    await tester.pumpWidget(const SizedBox());
    pending.complete(const HealthResult(HealthState.connected, version: '0.1.0'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
