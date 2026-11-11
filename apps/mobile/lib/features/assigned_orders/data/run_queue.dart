import 'dart:async';

import 'package:hive/hive.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'ids.dart';

/// Các thao tác chạy đơn gửi lên máy chủ.
enum RunOpKind { start, points, arrive, cancel, km }

/// Một thao tác chờ gửi; giữ trong Hive để sống qua mất mạng và tắt app.
class RunOp {
  RunOp({required this.clientId, required this.kind, required this.runId, required this.body});

  RunOp.fromJson(Map<String, dynamic> json)
    : clientId = json['clientId'] as String,
      kind = RunOpKind.values.byName(json['kind'] as String),
      runId = json['runId'] as String,
      body = Map<String, dynamic>.from(json['body'] as Map);

  final String clientId;
  final RunOpKind kind;
  final String runId;
  final Map<String, dynamic> body;

  Map<String, dynamic> toJson() => {'clientId': clientId, 'kind': kind.name, 'runId': runId, 'body': body};

  String get method => kind == RunOpKind.km ? 'PATCH' : 'POST';

  String get path {
    final run = Uri.encodeComponent(runId);
    return switch (kind) {
      RunOpKind.start => '/me/runs',
      RunOpKind.points => '/me/runs/$run/points',
      RunOpKind.arrive => '/me/runs/$run/arrive',
      RunOpKind.cancel => '/me/runs/$run/cancel',
      RunOpKind.km => '/me/runs/$run/km',
    };
  }
}

/// Máy chủ không nhận một thao tác (lượt đã bị đóng, đơn bị lấy lại...).
class RunRejection {
  const RunRejection({required this.runId, required this.kind, required this.code});
  final String runId;
  final RunOpKind kind;
  final String code;
}

/// Hàng chờ thao tác chạy đơn: gửi lần lượt theo thứ tự, mất mạng thì giữ và thử lại.
/// Máy chủ nhận lại cùng thao tác không ghi trùng (id lượt do app sinh, điểm có số thứ tự).
class RunQueue {
  RunQueue({required this.api, required this.box, required this.token, this.retryDelay = const Duration(seconds: 30)});

  final ApiClient api;
  final Box<dynamic> box;
  final String? Function() token;
  final Duration retryDelay;
  void Function(List<RunRejection>)? onRejected;
  void Function()? onSynced;
  bool _syncing = false;
  Timer? _retryTimer;

  List<RunOp> get pending =>
      (box.get('ops') as List? ?? []).map((item) => RunOp.fromJson(Map<String, dynamic>.from(item as Map))).toList();

  bool hasPending(String runId) => pending.any((op) => op.runId == runId);

  /// Thêm vào cuối hàng chờ rồi thử gửi ngay.
  Future<void> add(RunOpKind kind, String runId, Map<String, dynamic> body) async {
    await _save([...pending, RunOp(clientId: newUuid(), kind: kind, runId: runId, body: body)]);
    try {
      await sync();
    } on Exception {
      // Lỗi máy chủ tạm thời: giữ lại, hẹn thử sau.
    }
    _scheduleRetry();
  }

  /// Gửi lần lượt; trả các thao tác bị máy chủ từ chối (đã bỏ khỏi hàng chờ).
  Future<List<RunRejection>> sync() async {
    if (_syncing || token() == null) return [];
    _syncing = true;
    final rejected = <RunRejection>[];
    var sent = false;
    try {
      for (final op in pending) {
        try {
          await api.request(op.method, op.path, token: token(), body: op.body);
          sent = true;
        } on ConnectionException {
          break;
        } on ApiException catch (error) {
          if (error.statusCode < 400 || error.statusCode >= 500) rethrow;
          rejected.add(RunRejection(runId: op.runId, kind: op.kind, code: error.code));
        }
        await _remove(op.clientId);
      }
    } finally {
      _syncing = false;
      _scheduleRetry();
    }
    if (rejected.isNotEmpty) onRejected?.call(rejected);
    if (sent) onSynced?.call();
    return rejected;
  }

  void _scheduleRetry() {
    if (pending.isEmpty || token() == null) {
      _retryTimer?.cancel();
      _retryTimer = null;
      return;
    }
    if (_retryTimer != null) return;
    _retryTimer = Timer(retryDelay, () async {
      _retryTimer = null;
      try {
        await sync();
      } on Exception {
        _scheduleRetry();
      }
    });
  }

  Future<void> _remove(String clientId) => _save(pending.where((op) => op.clientId != clientId).toList());
  Future<void> _save(List<RunOp> ops) => box.put('ops', ops.map((op) => op.toJson()).toList());

  Future<void> clear() async {
    dispose();
    await box.delete('ops');
  }

  void dispose() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }
}
