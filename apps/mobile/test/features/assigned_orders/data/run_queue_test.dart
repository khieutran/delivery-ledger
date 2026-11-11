import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/assigned_orders/data/run_queue.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class RunApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = false;
  final calls = <String>[];
  final bodies = <Object?>[];

  /// Đường dẫn trả lỗi máy chủ, ví dụ lượt đã bị đóng.
  final failures = <String, ApiException>{};

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (offline) throw const ConnectionException();
    final failure = failures[path];
    if (failure != null) throw failure;
    calls.add('$method $path $token');
    bodies.add(body);
    return {'id': 'r1'};
  }
}

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late RunApi api;
  late RunQueue queue;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('run_queue_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('run_queue');
    api = RunApi();
    queue = RunQueue(api: api, box: box, token: () => 't');
  });
  tearDown(() async {
    queue.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('gửi lần lượt từng thao tác bằng token rồi làm trống hàng chờ', () async {
    await queue.add(RunOpKind.start, 'r1', {'id': 'r1', 'orderId': 'o1', 'startedAt': '2026-11-11T02:00:00Z'});
    await queue.add(RunOpKind.points, 'r1', {'points': <dynamic>[]});
    await queue.add(RunOpKind.arrive, 'r1', {'arrivedAt': '2026-11-11T02:20:00Z'});
    await queue.add(RunOpKind.km, 'r1', {'editedMeters': 2500});
    expect(api.calls, [
      'POST /me/runs t',
      'POST /me/runs/r1/points t',
      'POST /me/runs/r1/arrive t',
      'PATCH /me/runs/r1/km t',
    ]);
    expect(api.bodies.first, {'id': 'r1', 'orderId': 'o1', 'startedAt': '2026-11-11T02:00:00Z'});
    expect(queue.pending, isEmpty);
    expect(queue.hasPending('r1'), isFalse);
  });

  test('mất mạng thì giữ đúng thứ tự, có mạng gửi mỗi thao tác một lần', () async {
    api.offline = true;
    await queue.add(RunOpKind.start, 'r1', {'id': 'r1'});
    await queue.add(RunOpKind.cancel, 'r1', {});
    expect(queue.pending.map((op) => op.kind), [RunOpKind.start, RunOpKind.cancel]);
    expect(queue.hasPending('r1'), isTrue);

    // Mở lại app: hàng chờ vẫn còn.
    final reopened = RunQueue(api: api, box: box, token: () => 't');
    expect(reopened.pending, hasLength(2));

    api.offline = false;
    await reopened.sync();
    await reopened.sync();
    expect(api.calls, ['POST /me/runs t', 'POST /me/runs/r1/cancel t']);
    reopened.dispose();
  });

  test('máy chủ từ chối một thao tác thì bỏ thao tác đó, báo lại và gửi tiếp', () async {
    final rejected = <RunRejection>[];
    queue.onRejected = rejected.addAll;
    api.failures['/me/runs/r1/arrive'] = const ApiException('RUN_CLOSED', 'Lượt chạy đã bị hủy', 409);
    await queue.add(RunOpKind.arrive, 'r1', {});
    await queue.add(RunOpKind.points, 'r1', {'points': <dynamic>[]});
    expect(rejected.single.runId, 'r1');
    expect(rejected.single.kind, RunOpKind.arrive);
    expect(rejected.single.code, 'RUN_CLOSED');
    expect(api.calls, ['POST /me/runs/r1/points t']);
    expect(queue.pending, isEmpty);
  });

  test('lỗi máy chủ khác thì giữ lại để thử sau', () async {
    api.failures['/me/runs'] = const ApiException('INTERNAL', 'Lỗi', 500);
    await queue.add(RunOpKind.start, 'r1', {});
    expect(queue.pending, hasLength(1));
  });

  test('báo khi đã gửi xong', () async {
    var synced = 0;
    queue.onSynced = () => synced++;
    await queue.add(RunOpKind.start, 'r1', {});
    expect(synced, 1);
  });
}
