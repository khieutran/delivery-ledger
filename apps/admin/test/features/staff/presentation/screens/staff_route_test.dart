import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/staff/data/staff_route_repository.dart';
import 'package:so_giao_hang_admin/features/staff/presentation/screens/staff_page.dart';

import 'staff_page_test.dart' show FakeRepository, member;

Map<String, dynamic> stop(String id, String time) => {
  'id': id,
  'code': 'DH$id',
  'customerName': 'Khách $id',
  'district': 'Quận 3',
  'address': '$id Lê Lợi',
  'ceremonyTime': time,
};

class FakeRoutes implements StaffRouteRepository {
  final calls = <String>[];

  @override
  Future<StaffRoute> get(String courierId, DateTime day) async {
    calls.add('$courierId ${day.day}/${day.month}');
    if (day.day == 13) {
      return StaffRoute.fromJson({
        'company': {'name': 'Công ty Mẫu', 'address': '1 Nguyễn Huệ'},
        'nearMinutes': 60,
        'status': 'UNCONFIRMED',
        'confirmedAt': null,
        'reasons': <String>[],
        'stops': <dynamic>[],
      });
    }
    return StaffRoute.fromJson({
      'company': {'name': 'Công ty Mẫu', 'address': '1 Nguyễn Huệ'},
      'nearMinutes': 60,
      'status': 'NEEDS_RECONFIRM',
      'confirmedAt': '2026-11-11T03:15:00.000Z',
      'reasons': ['Có 1 đơn mới'],
      'stops': [stop('000002', '10:00'), stop('000001', '09:30'), stop('000003', '10:20')],
    });
  }
}

void main() {
  late FakeRoutes routes;

  setUp(() => routes = FakeRoutes());

  Future<void> open(WidgetTester tester, {Size size = const Size(1280, 900)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StaffPage(repository: FakeRepository(), routes: routes, today: () => DateTime(2026, 11, 11)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('nút Xem tuyến mở tuyến ngày mai theo thứ tự, trạng thái và cảnh báo', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(Key('route-${member.id}')));
    await tester.pumpAndSettle();

    expect(routes.calls.single, 's1 12/11');
    expect(find.text('Tuyến của ${member.fullName}'), findsOneWidget);
    expect(find.text('Cần chốt lại'), findsOneWidget);
    expect(find.text('• Có 1 đơn mới'), findsOneWidget);
    final names = tester.widgetList<Text>(find.textContaining(RegExp(r'^Khách \d'))).map((text) => text.data);
    expect(names, ['Khách 000002', 'Khách 000001', 'Khách 000003']);
    expect(find.text('Từ Công ty Mẫu'), findsOneWidget);
    expect(find.text('Sai thứ tự giờ'), findsOneWidget);
    expect(find.text('Từ DH000002 · sớm hơn 30 phút'), findsOneWidget);
    expect(find.text('Sát giờ'), findsOneWidget);
  });

  testWidgets('đổi sang ngày sau thì tải tuyến ngày đó', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(Key('route-${member.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ngày sau'));
    await tester.pumpAndSettle();
    expect(routes.calls.last, 's1 13/11');
    expect(find.text('Không có đơn ngày này'), findsOneWidget);
  });

  testWidgets('màn hẹp không tràn', (tester) async {
    await open(tester, size: const Size(390, 844));
    await tester.tap(find.byKey(Key('route-${member.id}')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
