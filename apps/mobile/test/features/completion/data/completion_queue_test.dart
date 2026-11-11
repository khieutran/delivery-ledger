import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/completion/data/completion_draft.dart';
import 'package:so_giao_hang/features/completion/data/completion_queue.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class CompletionApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = false;
  final calls = <String>[];
  final bodies = <Object?>[];
  final failures = <String, ApiException>{};

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (offline) throw const ConnectionException();
    final failure = failures[path];
    if (failure != null) throw failure;
    calls.add('$method $path');
    bodies.add(body);
    return {'id': 'x'};
  }
}

DraftPhoto photo(PhotoSlot slot, String id) => DraftPhoto(
  id: id,
  slot: slot,
  bytes: Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]),
  takenAt: DateTime.utc(2026, 11, 11, 3),
  lat: 10.7,
  lng: 106.7,
);

void main() {
  late Directory directory;
  late Box<dynamic> drafts;
  late Box<dynamic> ops;
  late CompletionApi api;
  late CompletionQueue queue;
  var now = DateTime.utc(2026, 11, 11, 3);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('completion_queue_test');
    Hive.init(directory.path);
    drafts = await Hive.openBox<dynamic>('completion_drafts');
    ops = await Hive.openBox<dynamic>('completion_ops');
    api = CompletionApi();
    now = DateTime.utc(2026, 11, 11, 3);
    queue = CompletionQueue(api: api, box: ops, token: () => 't', now: () => now);
  });
  tearDown(() async {
    queue.dispose();
    await Hive.close();
    await directory.delete(recursive: true);
  });

  group('bản nháp', () {
    test('lưu ảnh theo ô, mở lại box vẫn còn, chụp lại thay ảnh cũ, biết còn thiếu ô nào', () async {
      final store = CompletionDraftStore(drafts);
      var draft = store.get('o1');
      expect(draft.missing, [PhotoSlot.before, PhotoSlot.after, PhotoSlot.overview]);
      draft = draft.withPhoto(photo(PhotoSlot.before, 'p1'));
      await store.save(draft);
      await Hive.close();
      Hive.init(directory.path);
      drafts = await Hive.openBox<dynamic>('completion_drafts');
      final again = CompletionDraftStore(drafts).get('o1');
      expect(again.photos[PhotoSlot.before]!.id, 'p1');
      expect(again.photos[PhotoSlot.before]!.lat, 10.7);
      final replaced = again.withPhoto(photo(PhotoSlot.before, 'p2'));
      expect(replaced.photos[PhotoSlot.before]!.id, 'p2');
      expect(replaced.missing, [PhotoSlot.after, PhotoSlot.overview]);
      expect(replaced.withoutPhoto(PhotoSlot.before).photos, isEmpty);
      ops = await Hive.openBox<dynamic>('completion_ops');
    });

    test('đủ ba ô bắt buộc thì sẵn sàng; ô thêm không bắt buộc', () {
      var draft = CompletionDraft(orderId: 'o1');
      for (final (slot, id) in [(PhotoSlot.before, 'a'), (PhotoSlot.after, 'b')]) {
        draft = draft.withPhoto(photo(slot, id));
      }
      expect(draft.reportReady, isFalse);
      draft = draft.withPhoto(photo(PhotoSlot.overview, 'c'));
      expect(draft.reportReady, isTrue);
      expect(draft.reportPhotos.map((item) => item.id), ['a', 'b', 'c']);
    });
  });

  CompletionSubmission submission({String method = 'CASH', DraftPhoto? transfer}) => CompletionSubmission(
    orderId: 'o1',
    completionId: 'c1',
    completedAt: DateTime.utc(2026, 11, 11, 3, 30),
    photos: [photo(PhotoSlot.before, 'a'), photo(PhotoSlot.after, 'b'), photo(PhotoSlot.overview, 'c'), ?transfer],
    method: method,
    cashVnd: 1000000,
    note: '',
    transferPhotoId: transfer?.id,
  );

  test('gửi từng ảnh rồi gửi hoàn thành; xong thì trống hàng chờ', () async {
    var synced = 0;
    queue.onSynced = () => synced++;
    await queue.add(submission());
    expect(api.calls, [
      'POST /me/orders/o1/photos',
      'POST /me/orders/o1/photos',
      'POST /me/orders/o1/photos',
      'POST /me/orders/o1/complete',
    ]);
    expect((api.bodies.first! as Map)['kind'], 'BEFORE');
    expect((api.bodies.first! as Map)['data'], isA<String>());
    expect(api.bodies.last, {
      'id': 'c1',
      'completedAt': '2026-11-11T03:30:00.000Z',
      'photoIds': ['a', 'b', 'c'],
      'method': 'CASH',
      'cashVnd': 1000000,
      'note': '',
    });
    expect(queue.pending, isEmpty);
    expect(synced, 1);
  });

  test('chuyển khoản gửi kèm ảnh chuyển khoản và mã của nó', () async {
    await queue.add(submission(method: 'TRANSFER', transfer: photo(PhotoSlot.transfer, 't')));
    expect((api.bodies[3]! as Map)['kind'], 'TRANSFER');
    expect((api.bodies.last! as Map)['transferPhotoId'], 't');
    expect((api.bodies.last! as Map)['photoIds'], ['a', 'b', 'c']);
  });

  test('mất mạng giữa chừng: giữ lại, ảnh đã gửi không gửi lại, có mạng thì gửi tiếp', () async {
    api.failures['/me/orders/o1/complete'] = const ApiException('X', 'tạm lỗi', 503);
    await queue.add(submission());
    expect(queue.hasPending('o1'), isTrue);
    api.failures.clear();
    api.calls.clear();
    api.offline = true;
    await queue.sync();
    expect(queue.hasPending('o1'), isTrue);
    api.offline = false;
    await queue.sync();
    expect(api.calls, ['POST /me/orders/o1/complete']);
    expect(queue.pending, isEmpty);
  });

  test('máy chủ từ chối (đơn bị lấy lại): báo, bỏ khỏi hàng chờ, giữ ảnh 7 ngày rồi xóa', () async {
    final rejected = <CompletionRejection>[];
    queue.onRejected = rejected.addAll;
    api.failures['/me/orders/o1/photos'] = const ApiException('ORDER_NOT_FOUND', 'Đơn không còn được giao cho bạn', 404);
    await queue.add(submission());
    expect(rejected.single.orderId, 'o1');
    expect(rejected.single.code, 'ORDER_NOT_FOUND');
    expect(queue.hasPending('o1'), isFalse);
    expect(queue.kept.single.orderId, 'o1');
    now = now.add(const Duration(days: 8));
    await queue.sync();
    expect(queue.kept, isEmpty);
  });

  test('đơn đã hoàn thành từ máy khác: bỏ bản chờ, không coi là lỗi, báo đã đồng bộ để tải lại', () async {
    final rejected = <CompletionRejection>[];
    var synced = 0;
    queue.onRejected = rejected.addAll;
    queue.onSynced = () => synced++;
    api.failures['/me/orders/o1/complete'] = const ApiException('ORDER_ALREADY_COMPLETED', 'Đơn đã được hoàn thành', 409);
    await queue.add(submission());
    expect(rejected, isEmpty);
    expect(queue.pending, isEmpty);
    expect(queue.kept, isEmpty);
    expect(synced, 1);
  });
}
