import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang_admin/features/staff/data/staff_route_repository.dart';
import 'package:so_giao_hang_admin/features/staff/presentation/screens/staff_page.dart';

import 'staff_page_test.dart' show FakeRepository, member;

Map<String, dynamic> stop(
  String id,
  String time, {
  String status = 'CONTACTED',
  Map<String, dynamic>? run,
  String? late,
  int? arrivedLateMinutes,
}) => {
  'id': id,
  'code': 'DH$id',
  'customerName': 'Khách $id',
  'district': 'Quận 3',
  'address': '$id Lê Lợi',
  'ceremonyTime': time,
  'status': status,
  'run': run,
  'late': late,
  'arrivedLateMinutes': arrivedLateMinutes,
};

/// Lượt đã tới 09:42 giờ Việt Nam, xuất phát 09:10, GPS 3,4 km, nhân viên sửa 3,6 km.
const arrivedRun = {
  'id': 'run-1',
  'startedAt': '2026-11-12T02:10:00.000Z',
  'arrivedAt': '2026-11-12T02:42:00.000Z',
  'gpsMeters': 3400,
  'editedMeters': 3600,
  'editReason': '',
  'gpsState': 'OK',
  'hasPhoto': true,
  'photoTakenAt': '2026-11-12T02:42:00.000Z',
  'photoLat': 10.7769,
  'photoLng': 106.7009,
};

class FakeRoutes implements StaffRouteRepository {
  final calls = <String>[];
  final edits = <String>[];
  bool withRuns = false;

  @override
  Future<Uint8List> photo(String runId) async {
    calls.add('photo $runId');
    // PNG 1×1 điểm, đủ để Image.memory giải mã trong test.
    return base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
  }

  @override
  Future<void> editKm(String runId, int editedMeters, String reason) async {
    edits.add('$runId $editedMeters $reason');
  }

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
      'stops': withRuns
          ? [
              stop('000001', '09:30', status: 'ARRIVED', run: arrivedRun, arrivedLateMinutes: 12),
              stop(
                '000002',
                '10:00',
                status: 'ON_THE_WAY',
                late: 'LATE',
                run: {...arrivedRun, 'id': 'run-2', 'arrivedAt': null, 'hasPhoto': false, 'gpsMeters': null},
              ),
              stop('000003', '10:20', late: 'SOON'),
            ]
          : [stop('000002', '10:00'), stop('000001', '09:30'), stop('000003', '10:20')],
    });
  }
}

void main() {
  late FakeRoutes routes;

  setUp(() => routes = FakeRoutes());

  final opened = <Uri>[];

  Future<void> open(WidgetTester tester, {Size size = const Size(1280, 900)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StaffPage(
            repository: FakeRepository(),
            routes: routes,
            today: () => DateTime(2026, 11, 11),
            openUrl: (uri) async {
              opened.add(uri);
              return true;
            },
          ),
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

  testWidgets('tuyến hiện giờ chạy, km GPS và km đã sửa, nhãn trễ', (tester) async {
    routes.withRuns = true;
    await open(tester);
    await tester.tap(find.byKey(Key('route-${member.id}')));
    await tester.pumpAndSettle();
    expect(find.text('Xuất phát 09:10 · Tới 09:42'), findsOneWidget);
    expect(find.text('3,6 km (GPS 3,4 km)'), findsOneWidget);
    expect(find.text('Tới trễ 12 phút'), findsOneWidget);
    expect(find.text('Đang tới · xuất phát 09:10'), findsOneWidget);
    expect(find.text('Trễ'), findsOneWidget);
    expect(find.text('Sắp trễ'), findsOneWidget);
  });

  testWidgets('xem ảnh tới nơi và mở vị trí chụp trên bản đồ', (tester) async {
    routes.withRuns = true;
    await open(tester);
    await tester.tap(find.byKey(Key('route-${member.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('run-photo-run-1')));
    await tester.pumpAndSettle();
    expect(routes.calls.last, 'photo run-1');
    expect(find.byKey(const Key('arrival-photo')), findsOneWidget);
    expect(find.textContaining('Chụp lúc 09:42'), findsOneWidget);
    await tester.tap(find.byKey(const Key('photo-location')));
    await tester.pumpAndSettle();
    expect(opened.single.toString(), 'https://www.google.com/maps/search/?api=1&query=10.7769%2C106.7009');
  });

  testWidgets('quản lý sửa km kèm lý do, thiếu lý do thì báo lỗi', (tester) async {
    routes.withRuns = true;
    await open(tester);
    await tester.tap(find.byKey(Key('route-${member.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('run-edit-km-run-1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit-km-field')), '4,1');
    await tester.tap(find.byKey(const Key('edit-km-save')));
    await tester.pumpAndSettle();
    expect(find.text('Lý do từ 3 tới 200 ký tự'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('edit-km-reason')), 'Theo sổ km xe');
    await tester.tap(find.byKey(const Key('edit-km-save')));
    await tester.pumpAndSettle();
    expect(routes.edits.single, 'run-1 4100 Theo sổ km xe');
  });
}
