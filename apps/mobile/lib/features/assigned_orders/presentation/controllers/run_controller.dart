import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../data/courier_order.dart';
import '../../data/ids.dart';
import '../../data/location_tracker.dart';
import '../../data/photo_taker.dart';
import '../../data/run.dart';
import '../../data/run_queue.dart';
import '../../data/run_repository.dart';
import '../../data/track_meter.dart';
import '../../data/local_completions.dart';

enum StartOutcome { started, busy }

/// Ảnh đã chụp và số km đo được, chờ nhân viên xác nhận để Tới nơi.
class ArriveDraft {
  const ArriveDraft({required this.photo, required this.measure});
  final TakenPhoto photo;
  final TrackMeasure measure;
}

/// Đưa điểm lên hàng chờ mỗi khi gom đủ chừng này điểm.
const _pointsPerBatch = 20;

/// Chạy đơn trên máy: Xuất phát, ghi vị trí, Tới nơi, Hủy xuất phát. Mọi thao tác lưu trên máy trước
/// rồi gửi qua hàng chờ nên làm được khi mất mạng.
class RunController extends ChangeNotifier {
  RunController({
    required this.repository,
    required this.queue,
    required this.tracker,
    required this.camera,
    DateTime Function()? now,
  }) : _now = now ?? (() => DateTime.now().toUtc()),
       _active = repository.active,
       _finished = repository.finished;

  final RunRepository repository;
  final RunQueue queue;
  final LocationTracker tracker;
  final PhotoTaker camera;
  final DateTime Function() _now;
  LocalRun? _active;
  Map<String, LocalRun> _finished;
  StreamSubscription<LocationFix>? _subscription;

  LocalRun? get active => _active;

  /// Mã các đơn đang chạy thì bị quản lý lấy lại hoặc hủy, để báo nhân viên tới khi đăng xuất.
  List<String> takenOrders = [];

  bool get consentShown => repository.consentShown;

  Future<void> markConsentShown() => repository.markConsentShown();

  /// Lượt máy đang biết của một đơn (đang chạy, đã tới hoặc đã hủy chưa đồng bộ xong).
  LocalRun? localRun(String orderId) => _active?.orderId == orderId ? _active : _finished[orderId];

  /// Bản hoàn thành đơn chờ gửi (Phase 6); null khi chưa nối (test cũ, trang chưa có).
  LocalCompletions? completions;

  /// Trạng thái đơn sau khi tính cả thao tác trên máy chưa gửi lên (chạy đơn, rồi hoàn thành đơn).
  String statusOf(String orderId, String serverStatus) {
    final run = localRun(orderId);
    final afterRun = run == null
        ? serverStatus
        : switch (run.state) {
            LocalRunState.running => 'ON_THE_WAY',
            LocalRunState.arrived => serverStatus == 'COMPLETED' ? 'COMPLETED' : 'ARRIVED',
            LocalRunState.cancelled => serverStatus == 'ON_THE_WAY' ? 'CONTACTED' : serverStatus,
          };
    return completions?.statusOf(orderId, afterRun) ?? afterRun;
  }

  bool isUnsynced(String orderId) {
    final run = localRun(orderId);
    return (run != null && queue.hasPending(run.runId)) || (completions?.isUnsynced(orderId) ?? false);
  }

  Future<StartOutcome> start(CourierOrder order) async {
    if (_active != null) return StartOutcome.busy;
    final run = LocalRun(runId: newUuid(), orderId: order.id, orderCode: order.code, startedAt: _now());
    run.gpsDenied = !await tracker.ensureAccess();
    if (run.gpsDenied) run.gpsState = GpsState.none;
    _active = run;
    await repository.saveActive(run);
    notifyListeners();
    _listen(run);
    await queue.add(RunOpKind.start, run.runId, {
      'id': run.runId,
      'orderId': order.id,
      'startedAt': run.startedAt.toIso8601String(),
    });
    notifyListeners();
    return StartOutcome.started;
  }

  /// Mở app lại khi còn lượt đang mở: ghi tiếp vị trí.
  Future<void> resume() async {
    final run = _active;
    if (run == null || run.gpsDenied || _subscription != null) return;
    _listen(run);
  }

  void _listen(LocalRun run) {
    if (run.gpsDenied) return;
    _subscription = tracker
        .start(title: 'Đang chạy đơn ${run.orderCode}', text: 'Đang ghi quãng đường')
        .listen((fix) => _record(run, fix));
  }

  Future<void> _record(LocalRun run, LocationFix fix) async {
    if (_active?.runId != run.runId) return;
    final seq = run.points.isEmpty ? 0 : run.points.last.seq + 1;
    run.points = [
      ...run.points,
      RunPoint(seq: seq, lat: fix.lat, lng: fix.lng, accuracy: fix.accuracy, recordedAt: fix.time),
    ];
    await repository.saveActive(run);
    if (seq - run.sentSeq >= _pointsPerBatch) await _flushPoints(run);
  }

  Future<void> _flushPoints(LocalRun run) async {
    final unsent = run.points.where((point) => point.seq > run.sentSeq).toList();
    if (unsent.isEmpty) return;
    run.sentSeq = unsent.last.seq;
    await repository.saveActive(run);
    await queue.add(RunOpKind.points, run.runId, {'points': unsent.map((point) => point.toJson()).toList()});
  }

  Future<void> _stopTracking() async {
    await _subscription?.cancel();
    _subscription = null;
    await tracker.stop();
  }

  /// Chụp ảnh tới nơi. Chụp xong thì dừng ghi vị trí và đo km; tắt máy ảnh thì trả null và ghi tiếp.
  Future<ArriveDraft?> takeArrivalPhoto() async {
    final run = _active;
    if (run == null) return null;
    final photo = await camera.take();
    if (photo == null) return null;
    await _stopTracking();
    final measure = run.gpsDenied ? const TrackMeasure(null, GpsState.none) : measureTrack(run.points);
    return ArriveDraft(photo: photo, measure: measure);
  }

  /// Lưu Tới nơi với km GPS và km nhân viên sửa (nếu có).
  Future<void> confirmArrive(ArriveDraft draft, {int? editedMeters}) async {
    final run = _active;
    if (run == null) return;
    await _flushPoints(run);
    run
      ..state = LocalRunState.arrived
      ..arrivedAt = _now()
      ..gpsMeters = draft.measure.meters
      ..gpsState = draft.measure.state
      ..editedMeters = editedMeters
      ..photoBase64 = base64Encode(draft.photo.bytes)
      ..points = const [];
    await _finish(run);
    await queue.add(RunOpKind.arrive, run.runId, {
      'arrivedAt': run.arrivedAt!.toIso8601String(),
      'gpsMeters': run.gpsMeters,
      'gpsState': run.gpsState.wire,
      'editedMeters': editedMeters,
      'photo': {
        'data': run.photoBase64,
        'takenAt': draft.photo.takenAt.toUtc().toIso8601String(),
        'lat': draft.photo.lat,
        'lng': draft.photo.lng,
        'accuracy': draft.photo.accuracy,
      },
    });
    notifyListeners();
  }

  /// Nhân viên chỉ sửa km trong ngày tới nơi (giờ Việt Nam); sau đó nhờ quản lý.
  bool canEditKm(String orderId) {
    final run = _finished[orderId];
    final arrivedAt = run?.arrivedAt;
    if (run == null || run.state != LocalRunState.arrived || arrivedAt == null) return false;
    String vnDay(DateTime time) => time.toUtc().add(const Duration(hours: 7)).toIso8601String().substring(0, 10);
    return vnDay(arrivedAt) == vnDay(_now());
  }

  /// Sửa km của đơn đã tới; gửi qua hàng chờ nên làm được khi mất mạng.
  Future<void> editKm(String orderId, int editedMeters) async {
    final run = _finished[orderId];
    if (run == null || !canEditKm(orderId)) return;
    run.editedMeters = editedMeters;
    _finished = {..._finished, orderId: run};
    await repository.saveFinished(run);
    notifyListeners();
    await queue.add(RunOpKind.km, run.runId, {'editedMeters': editedMeters});
    notifyListeners();
  }

  /// Hủy xuất phát: đơn về Đã liên hệ, quãng đường đã ghi bị bỏ.
  Future<void> cancelRun() async {
    final run = _active;
    if (run == null) return;
    await _stopTracking();
    run
      ..state = LocalRunState.cancelled
      ..points = const [];
    await _finish(run);
    await queue.add(RunOpKind.cancel, run.runId, {});
    notifyListeners();
  }

  /// Quản lý đã lấy lại hoặc hủy đơn đang chạy: dừng ghi, máy chủ đã đóng lượt.
  Future<void> orderTaken(String orderId) async {
    final run = _active;
    if (run == null || run.orderId != orderId) return;
    await _stopTracking();
    _active = null;
    await repository.saveActive(null);
    takenOrders = {...takenOrders, run.orderCode}.toList();
    notifyListeners();
  }

  /// Đối chiếu với đơn đang giữ vừa tải từ máy chủ: đơn đang chạy không còn của mình thì dừng ghi;
  /// lượt đã tới đã gửi xong thì lấy km trên máy chủ (quản lý có thể đã sửa);
  /// bỏ lượt đã xong của đơn đã rời đi, và lượt đã hủy khi đã gửi xong.
  Future<void> reconcile(List<CourierOrder> held) async {
    final ids = {for (final order in held) order.id};
    final running = _active;
    if (running != null && !ids.contains(running.orderId)) await orderTaken(running.orderId);
    var changed = false;
    for (final order in held) {
      final local = _finished[order.id];
      final server = order.run;
      if (local == null || server == null || server.id != local.runId || server.arrivedAt == null) continue;
      if (queue.hasPending(local.runId) || server.editedMeters == local.editedMeters) continue;
      local.editedMeters = server.editedMeters;
      await repository.saveFinished(local);
      changed = true;
    }
    if (changed) {
      _finished = {..._finished};
      notifyListeners();
    }
    final stale = _finished.values
        .where(
          (run) =>
              !ids.contains(run.orderId) || (run.state == LocalRunState.cancelled && !queue.hasPending(run.runId)),
        )
        .map((run) => run.orderId)
        .toList();
    if (stale.isEmpty) return;
    _finished = {..._finished}..removeWhere((key, _) => stale.contains(key));
    await repository.removeFinished(stale);
    notifyListeners();
  }

  /// Máy chủ không nhận một thao tác của lượt (lượt đã bị đóng, đơn bị lấy lại): bỏ lượt trên máy.
  Future<void> runRejected(String runId) async {
    final running = _active;
    if (running != null && running.runId == runId) {
      await orderTaken(running.orderId);
      return;
    }
    final orderIds = _finished.values.where((run) => run.runId == runId).map((run) => run.orderId).toList();
    if (orderIds.isEmpty) return;
    _finished = {..._finished}..removeWhere((key, _) => orderIds.contains(key));
    await repository.removeFinished(orderIds);
    notifyListeners();
  }

  /// Đăng xuất: dừng ghi vị trí; dữ liệu trên máy do màn đăng xuất xóa.
  Future<void> stopForLogout() async {
    await _stopTracking();
    _active = null;
    _finished = {};
    takenOrders = [];
    notifyListeners();
  }

  Future<void> _finish(LocalRun run) async {
    _active = null;
    await repository.saveActive(null);
    _finished = {..._finished, run.orderId: run};
    await repository.saveFinished(run);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
