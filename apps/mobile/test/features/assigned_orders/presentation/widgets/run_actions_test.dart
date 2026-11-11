import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/app/app_theme.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/photo_taker.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_queue.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/run_controller.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/delivery_card.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/widgets/run_actions.dart';

import '../../../../support/run_fakes.dart';

CourierOrder order(String id, {String status = 'CONTACTED'}) => CourierOrder.fromJson({
  'id': id,
  'code': 'DH$id',
  'status': status,
  'customerName': 'Khách $id',
  'address': '$id Lê Lợi',
  'district': 'Quận 3',
  'ceremonyDate': '2026-11-12',
});

final _t0 = DateTime.utc(2026, 11, 11, 2);

/// Lưu Hive và hàng chờ chạy bất đồng bộ thật: cho chúng một nhịp rồi mới vẽ lại.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pumpAndSettle();
  }
}

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late RecordingApi api;
  late FakeTracker tracker;
  late FakeCamera camera;
  late RunQueue queue;
  late RunController runs;
  late List<String> directions;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('run_actions_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('runs', bytes: Uint8List(0));
    api = RecordingApi();
    tracker = FakeTracker();
    camera = FakeCamera()
      ..next = TakenPhoto(
        bytes: tinyJpeg,
        takenAt: _t0,
        lat: 10.78,
        lng: 106.7,
      );
    queue = RunQueue(api: api, box: box, token: () => 't');
    runs = RunController(repository: RunRepository(box), queue: queue, tracker: tracker, camera: camera, now: () => _t0);
    directions = [];
  });
  tearDown(() async {
    queue.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<void> show(WidgetTester tester, {Size size = const Size(400, 900), double textScale = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final orders = [order('1'), order('2')];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: ListenableBuilder(
              listenable: runs,
              builder: (context, _) => ListView(
                children: [
                  // Như app: thẻ giao (Xuất phát, Tới nơi) và các nút của chi tiết đơn (Hủy, Xem ảnh, Sửa km).
                  for (final (index, item) in orders.indexed)
                    Builder(
                      builder: (context) {
                        final flows = RunFlows(controller: runs, onDirections: (target) async => directions.add(target.id));
                        final status = runs.statusOf(item.id, item.status);
                        final local = runs.localRun(item.id);
                        return Column(
                          children: [
                            DeliveryCard(
                              order: item,
                              index: index + 1,
                              status: status,
                              startedAt: local?.startedAt,
                              arrivedAt: local?.arrivedAt,
                              meters: local?.meters,
                              unsynced: runs.isUnsynced(item.id),
                              primary: switch (status) {
                                'CONTACTED' =>
                                  index == 0 && runs.active == null ? DeliveryPrimary.startSolid : DeliveryPrimary.startOutline,
                                'ON_THE_WAY' => DeliveryPrimary.arrive,
                                _ => DeliveryPrimary.none,
                              },
                              onPrimary: () => status == 'ON_THE_WAY' ? flows.arrive(context) : flows.start(context, item),
                            ),
                            if (status == 'ON_THE_WAY')
                              TextButton(
                                key: Key('run-cancel-${item.id}'),
                                onPressed: () => flows.cancel(context, item),
                                child: const Text('Hủy xuất phát'),
                              ),
                            if (status == 'ARRIVED' && local?.photoBase64 != null)
                              TextButton(
                                key: Key('run-photo-${item.id}'),
                                onPressed: () => flows.showPhoto(context, local!.photoBase64!),
                                child: const Text('Xem ảnh'),
                              ),
                            if (status == 'ARRIVED' && local != null && runs.canEditKm(item.id))
                              TextButton(
                                key: Key('run-edit-km-${item.id}'),
                                onPressed: () => flows.editKm(context, item, local),
                                child: const Text('Sửa km'),
                              ),
                          ],
                        );
                      },
                    ),
                  Builder(
                    builder: (context) => TextButton(
                      key: const Key('logout'),
                      onPressed: () async {
                        final ok = await confirmLogoutWhileRunning(context, runs);
                        directions.add('logout:$ok');
                      },
                      child: const Text('Đăng xuất'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> start(WidgetTester tester, String id, {bool openMaps = false}) async {
    await tester.tap(find.byKey(Key('run-start-$id')));
    await settle(tester);
    if (find.byKey(const Key('location-consent-ok')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('location-consent-ok')));
      await settle(tester);
    }
    await tester.tap(find.byKey(Key(openMaps ? 'run-open-maps' : 'run-skip-maps')));
    await settle(tester);
  }

  testWidgets('Xuất phát nổi bật ở đơn đầu chưa tới, các đơn khác vẫn Xuất phát được', (tester) async {
    await show(tester);
    expect(find.descendant(of: find.byKey(const Key('run-start-1')), matching: find.text('Xuất phát')), findsOneWidget);
    expect(tester.widget(find.byKey(const Key('run-start-1'))), isA<FilledButton>());
    expect(tester.widget(find.byKey(const Key('run-start-2'))), isA<OutlinedButton>());
  });

  testWidgets('lần đầu giải thích trước khi xin quyền vị trí, sau đó hỏi mở Chỉ đường', (tester) async {
    await show(tester);
    await tester.tap(find.byKey(const Key('run-start-1')));
    await settle(tester);
    expect(find.textContaining('chỉ ghi vị trí trong lúc chạy đơn'), findsOneWidget);
    expect(tracker.running, isFalse);
    await tester.tap(find.byKey(const Key('location-consent-ok')));
    await settle(tester);
    expect(tracker.running, isTrue);
    expect(find.text('Mở Chỉ đường tới DH1?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('run-open-maps')));
    await settle(tester);
    expect(directions, ['1']);

    // Lần sau không hỏi lại phần giải thích.
    await tester.tap(find.byKey(const Key('run-cancel-1')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('run-cancel-confirm')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('run-start-1')));
    await settle(tester);
    expect(find.byKey(const Key('location-consent-ok')), findsNothing);
  });

  testWidgets('Đang tới có Tới nơi và Hủy xuất phát; đơn khác không Xuất phát được', (tester) async {
    await show(tester);
    await start(tester, '1');
    expect(find.byKey(const Key('run-arrive-1')), findsOneWidget);
    expect(find.byKey(const Key('run-cancel-1')), findsOneWidget);
    expect(find.text('Đang giao · xuất phát 09:00'), findsOneWidget);
    await tester.tap(find.byKey(const Key('run-start-2')));
    await settle(tester);
    expect(find.text('Đang chạy đơn DH1. Tới nơi hoặc Hủy xuất phát đơn đó trước.'), findsOneWidget);
  });

  testWidgets('Tới nơi: chụp ảnh, xác nhận km rồi hiện Đã tới kèm km và xem được ảnh', (tester) async {
    await show(tester);
    await start(tester, '1');
    await tracker.emit(0, _t0);
    await tracker.emit(1000, _t0.add(const Duration(minutes: 3)));
    await tester.tap(find.byKey(const Key('run-arrive-1')));
    await settle(tester);
    expect(find.text('Km GPS: 1,0 km'), findsOneWidget);
    await tester.tap(find.byKey(const Key('arrive-save')));
    await settle(tester);
    expect(find.text('Đã giao 09:00 · 1,0 km'), findsOneWidget);
    await tester.tap(find.byKey(const Key('run-photo-1')));
    await settle(tester);
    expect(find.byKey(const Key('arrival-photo')), findsOneWidget);
  });

  testWidgets('chụp ảnh lỗi thì không cho Tới nơi và hướng dẫn cấp quyền máy ảnh', (tester) async {
    await show(tester);
    await start(tester, '1');
    camera.error = const CameraUnavailable('bị chặn');
    await tester.tap(find.byKey(const Key('run-arrive-1')));
    await settle(tester);
    expect(find.textContaining('Cần chụp một ảnh tại nơi giao'), findsOneWidget);
    expect(find.textContaining('Cài đặt > Ứng dụng > Sổ Giao Hàng > Quyền > Máy ảnh'), findsOneWidget);
    expect(runs.active, isNotNull);
  });

  testWidgets('tắt máy ảnh không chụp thì vẫn Đang tới', (tester) async {
    await show(tester);
    await start(tester, '1');
    camera.next = null;
    await tester.tap(find.byKey(const Key('run-arrive-1')));
    await settle(tester);
    expect(find.text('Chưa chụp ảnh nên chưa Tới nơi.'), findsOneWidget);
    expect(find.byKey(const Key('run-arrive-1')), findsOneWidget);
  });

  testWidgets('đăng xuất khi đang chạy thì hỏi lại; đồng ý thì dừng ghi', (tester) async {
    await show(tester);
    await start(tester, '1');
    await tester.tap(find.byKey(const Key('logout')));
    await settle(tester);
    expect(find.textContaining('Đang chạy đơn DH1'), findsWidgets);
    await tester.tap(find.text('Ở lại'));
    await settle(tester);
    expect(directions.last, 'logout:false');
    expect(tracker.running, isTrue);
    await tester.tap(find.byKey(const Key('logout')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('logout-while-running')));
    await settle(tester);
    expect(directions.last, 'logout:true');
    expect(tracker.running, isFalse);
  });

  testWidgets('mất mạng thì ghi Chưa đồng bộ trên đơn', (tester) async {
    api.offline = true;
    await show(tester);
    await start(tester, '1');
    expect(find.text('Chưa đồng bộ'), findsOneWidget);
    queue.dispose();
  });

  testWidgets('sửa km ngay trên màn xác nhận: hiện km GPS, đổi số thì gửi số đã sửa', (tester) async {
    await show(tester);
    await start(tester, '1');
    await tracker.emit(0, _t0);
    await tracker.emit(1000, _t0.add(const Duration(minutes: 3)));
    await tester.tap(find.byKey(const Key('run-arrive-1')));
    await settle(tester);
    expect(find.widgetWithText(TextFormField, '1,0'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('arrive-km')), '1,4');
    await tester.tap(find.byKey(const Key('arrive-save')));
    await settle(tester);
    expect(find.text('Đã giao 09:00 · 1,4 km'), findsOneWidget);
    expect(runs.localRun('1')!.gpsMeters, closeTo(1000, 5));
    expect(runs.localRun('1')!.editedMeters, 1400);
  });

  testWidgets('không có GPS thì phải nhập km mới Lưu được', (tester) async {
    tracker.granted = false;
    await show(tester);
    await start(tester, '1');
    await tester.tap(find.byKey(const Key('run-arrive-1')));
    await settle(tester);
    expect(find.text('Không có GPS, nhập số km của chặng'), findsOneWidget);
    await tester.tap(find.byKey(const Key('arrive-save')));
    await settle(tester);
    expect(find.text('Nhập số km từ 0 tới 500'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('arrive-km')), '2,5');
    await tester.tap(find.byKey(const Key('arrive-save')));
    await settle(tester);
    expect(find.text('Đã giao 09:00 · 2,5 km'), findsOneWidget);
  });

  testWidgets('đơn đã tới trong ngày có Sửa km; lưu thì gửi số mới', (tester) async {
    await show(tester);
    await start(tester, '1');
    await tester.tap(find.byKey(const Key('run-arrive-1')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('arrive-km')), '1');
    await tester.tap(find.byKey(const Key('arrive-save')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('run-edit-km-1')));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('edit-km-field')), '3,2');
    await tester.tap(find.byKey(const Key('edit-km-save')));
    await settle(tester);
    expect(find.text('Đã giao 09:00 · 3,2 km'), findsOneWidget);
    final runId = runs.localRun('1')!.runId;
    expect(api.calls.last, 'PATCH /me/runs/$runId/km');
  });

  testWidgets('màn 320 điểm chữ 1,5 lần không tràn', (tester) async {
    await show(tester, size: const Size(320, 640), textScale: 1.5);
    await start(tester, '1');
    expect(tester.takeException(), isNull);
  });
}
