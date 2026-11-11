import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/photo_taker.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_queue.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_repository.dart';
import 'package:so_giao_hang/features/assigned_orders/presentation/controllers/run_controller.dart';

import '../../../../support/run_fakes.dart';

Map<String, dynamic> orderJson(String id) => {
  'id': id,
  'code': 'DH$id',
  'status': 'CONTACTED',
  'address': '$id Lê Lợi',
  'district': 'Quận 3',
  'ceremonyDate': '2026-11-12',
};

CourierOrder order(String id) => CourierOrder.fromJson(orderJson(id));

final _t0 = DateTime.utc(2026, 11, 11, 2);
final _photo = TakenPhoto(
  bytes: Uint8List.fromList([0xff, 0xd8, 0xff, 0xdb, 0, 0, 0xff, 0xd9]),
  takenAt: _t0.add(const Duration(minutes: 6)),
  lat: 10.79,
  lng: 106.7,
  accuracy: 7,
);

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late RecordingApi api;
  late FakeTracker tracker;
  late FakeCamera camera;
  late RunQueue queue;
  late RunController controller;

  RunController build() => RunController(
    repository: RunRepository(box),
    queue: queue,
    tracker: tracker,
    camera: camera,
    now: () => _t0,
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('run_controller_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('runs', bytes: Uint8List(0));
    api = RecordingApi();
    tracker = FakeTracker();
    camera = FakeCamera()..next = _photo;
    queue = RunQueue(api: api, box: box, token: () => 't');
    controller = build();
  });
  tearDown(() async {
    queue.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('Xuất phát mở luồng vị trí kèm thông báo thường trực và gửi lượt chạy', () async {
    expect(await controller.start(order('1')), StartOutcome.started);
    expect(tracker.running, isTrue);
    expect(tracker.title, 'Đang chạy đơn DH1');
    expect(tracker.text, 'Đang ghi quãng đường');
    expect(controller.active!.orderId, '1');
    expect(controller.statusOf('1', 'CONTACTED'), 'ON_THE_WAY');
    expect(api.calls, ['POST /me/runs']);
    final body = api.bodies['POST /me/runs']! as Map;
    expect(body['orderId'], '1');
    expect(body['id'], controller.active!.runId);
  });

  test('không cho Xuất phát lượt thứ hai khi đang chạy', () async {
    await controller.start(order('1'));
    expect(await controller.start(order('2')), StartOutcome.busy);
    expect(controller.active!.orderId, '1');
  });

  test('Tới nơi: chụp ảnh thì dừng ghi, đo km, gửi điểm còn lại trước rồi mới gửi Tới nơi', () async {
    await controller.start(order('1'));
    for (var i = 0; i <= 10; i++) {
      await tracker.emit(i * 100.0, _t0.add(Duration(seconds: i * 20)));
    }
    final draft = await controller.takeArrivalPhoto();
    expect(tracker.running, isFalse);
    expect(draft!.measure.meters, closeTo(1000, 5));
    expect(draft.measure.state, GpsState.ok);

    await controller.confirmArrive(draft, editedMeters: 1200);
    expect(controller.active, isNull);
    expect(controller.statusOf('1', 'ON_THE_WAY'), 'ARRIVED');
    expect(controller.localRun('1')!.editedMeters, 1200);
    final runId = controller.localRun('1')!.runId;
    expect(api.calls, ['POST /me/runs', 'POST /me/runs/$runId/points', 'POST /me/runs/$runId/arrive']);
    final arrive = api.bodies['POST /me/runs/$runId/arrive']! as Map;
    expect(arrive['gpsMeters'], closeTo(1000, 5));
    expect(arrive['editedMeters'], 1200);
    expect(arrive['gpsState'], 'OK');
    expect((arrive['photo'] as Map)['data'], isNotEmpty);
    expect((api.bodies['POST /me/runs/$runId/points']! as Map)['points'], hasLength(11));
  });

  test('chụp ảnh bị hủy hoặc lỗi thì chưa Tới nơi và vẫn đang ghi', () async {
    await controller.start(order('1'));
    camera.next = null;
    expect(await controller.takeArrivalPhoto(), isNull);
    camera.error = const CameraUnavailable('Máy ảnh không mở được');
    await expectLater(controller.takeArrivalPhoto(), throwsA(isA<CameraUnavailable>()));
    expect(tracker.running, isTrue);
    expect(controller.active, isNotNull);
  });

  test('Hủy xuất phát dừng ghi, bỏ điểm và gửi hủy', () async {
    await controller.start(order('1'));
    await tracker.emit(0, _t0);
    final runId = controller.active!.runId;
    await controller.cancelRun();
    expect(tracker.running, isFalse);
    expect(controller.active, isNull);
    expect(controller.statusOf('1', 'ON_THE_WAY'), 'CONTACTED');
    expect(api.calls.last, 'POST /me/runs/$runId/cancel');
  });

  test('đơn bị lấy lại thì dừng ghi, không gửi hủy', () async {
    await controller.start(order('1'));
    await controller.orderTaken('1');
    expect(tracker.running, isFalse);
    expect(controller.active, isNull);
    expect(api.calls, ['POST /me/runs']);
  });

  test('đăng xuất khi đang chạy thì dừng ghi vị trí', () async {
    await controller.start(order('1'));
    await controller.stopForLogout();
    expect(tracker.running, isFalse);
  });

  test('mở lại app có lượt đang mở thì mở lại luồng vị trí và giữ điểm đã ghi', () async {
    await controller.start(order('1'));
    await tracker.emit(0, _t0);
    await tracker.emit(300, _t0.add(const Duration(seconds: 60)));
    await tracker.stop();

    final reopened = build();
    await reopened.resume();
    expect(tracker.running, isTrue);
    expect(reopened.active!.orderId, '1');
    expect(reopened.active!.points, hasLength(2));
  });

  test('không cho quyền vị trí vẫn chạy đơn được, không ghi điểm, km để nhân viên nhập', () async {
    tracker.granted = false;
    expect(await controller.start(order('1')), StartOutcome.started);
    expect(tracker.running, isFalse);
    final draft = await controller.takeArrivalPhoto();
    expect(draft!.measure.meters, isNull);
    expect(draft.measure.state, GpsState.none);
  });

  test('mất mạng thì vẫn chạy và tới nơi được, thao tác nằm trong hàng chờ', () async {
    api.offline = true;
    await controller.start(order('1'));
    final draft = await controller.takeArrivalPhoto();
    await controller.confirmArrive(draft!, editedMeters: 500);
    expect(controller.statusOf('1', 'CONTACTED'), 'ARRIVED');
    expect(controller.isUnsynced('1'), isTrue);
    expect(queue.pending.map((op) => op.kind), [RunOpKind.start, RunOpKind.arrive]);
  });

  test('đối chiếu với đơn máy chủ: đơn đang chạy biến mất thì dừng ghi, lượt bị từ chối thì bỏ', () async {
    await controller.start(order('1'));
    await controller.reconcile([order('2')]);
    expect(tracker.running, isFalse);
    expect(controller.active, isNull);

    await controller.start(order('2'));
    final runId = controller.active!.runId;
    await controller.runRejected(runId);
    expect(controller.active, isNull);
    expect(controller.statusOf('2', 'CONTACTED'), 'CONTACTED');
  });

  test('đơn đang chạy bị lấy lại thì ghi mã đơn để báo nhân viên; đăng xuất thì bỏ', () async {
    await controller.start(order('1'));
    await controller.reconcile([order('2')]);
    expect(controller.takenOrders, ['DH1']);

    await controller.start(order('2'));
    await controller.runRejected(controller.active!.runId);
    expect(controller.takenOrders, ['DH1', 'DH2']);

    await controller.stopForLogout();
    expect(controller.takenOrders, isEmpty);
  });

  test('lượt đã tới đã gửi xong thì lấy km quản lý sửa trên máy chủ', () async {
    await controller.start(order('1'));
    final draft = await controller.takeArrivalPhoto();
    await controller.confirmArrive(draft!, editedMeters: 2500);
    final runId = controller.localRun('1')!.runId;
    CourierOrder edited(int? meters) => CourierOrder.fromJson({
      ...orderJson('1'),
      'status': 'ARRIVED',
      'run': {
        'id': runId,
        'startedAt': _t0.toIso8601String(),
        'arrivedAt': _t0.add(const Duration(minutes: 7)).toIso8601String(),
        'gpsMeters': 2000,
        'editedMeters': meters,
        'gpsState': 'OK',
        'hasPhoto': true,
      },
    });

    await controller.reconcile([edited(2800)]);
    expect(controller.localRun('1')!.editedMeters, 2800);
    expect(controller.localRun('1')!.photoBase64, isNotNull);

    // Nhân viên vừa sửa trên máy, chưa gửi xong: giữ số trên máy.
    api.offline = true;
    await controller.editKm('1', 3000);
    await controller.reconcile([edited(2800)]);
    expect(controller.localRun('1')!.editedMeters, 3000);
  });

  test('đối chiếu giữ lượt đã tới của đơn còn giữ, bỏ lượt của đơn đã rời đi', () async {
    await controller.start(order('1'));
    final draft = await controller.takeArrivalPhoto();
    await controller.confirmArrive(draft!);
    await controller.reconcile([order('1')]);
    expect(controller.localRun('1'), isNotNull);
    await controller.reconcile([]);
    expect(controller.localRun('1'), isNull);
  });

  test('sửa km của lượt đã tới trong ngày; qua ngày thì không sửa được trên máy', () async {
    await controller.start(order('1'));
    final draft = await controller.takeArrivalPhoto();
    await controller.confirmArrive(draft!);
    expect(controller.canEditKm('1'), isTrue);
    await controller.editKm('1', 2300);
    expect(controller.localRun('1')!.editedMeters, 2300);
    final runId = controller.localRun('1')!.runId;
    expect(api.calls.last, 'PATCH /me/runs/$runId/km');
    expect(api.bodies['PATCH /me/runs/$runId/km'], {'editedMeters': 2300});

    final nextDay = RunController(
      repository: RunRepository(box),
      queue: queue,
      tracker: tracker,
      camera: camera,
      now: () => _t0.add(const Duration(days: 1)),
    );
    expect(nextDay.canEditKm('1'), isFalse);
  });
}
