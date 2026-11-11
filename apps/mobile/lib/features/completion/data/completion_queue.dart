import 'dart:async';

import 'package:hive/hive.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'completion_draft.dart';

/// Một lần bấm Xác nhận hoàn thành, chờ gửi: ảnh (gửi từng cái) rồi bản hoàn thành (specs/011 R1).
class CompletionSubmission {
  CompletionSubmission({
    required this.orderId,
    required this.completionId,
    required this.completedAt,
    required this.photos,
    required this.method,
    required this.cashVnd,
    required this.note,
    this.transferPhotoId,
    Set<String>? sentPhotoIds,
    this.rejectedAt,
  }) : sentPhotoIds = sentPhotoIds ?? {};

  factory CompletionSubmission.fromJson(Map<String, dynamic> json) => CompletionSubmission(
    orderId: json['orderId'] as String,
    completionId: json['completionId'] as String,
    completedAt: DateTime.parse(json['completedAt'] as String),
    photos: [for (final item in json['photos'] as List) DraftPhoto.fromJson(Map<String, dynamic>.from(item as Map))],
    method: json['method'] as String,
    cashVnd: (json['cashVnd'] as num).toInt(),
    note: json['note'] as String? ?? '',
    transferPhotoId: json['transferPhotoId'] as String?,
    sentPhotoIds: {...List<String>.from(json['sent'] as List? ?? [])},
    rejectedAt: json['rejectedAt'] == null ? null : DateTime.parse(json['rejectedAt'] as String),
  );

  final String orderId, completionId, method, note;
  final DateTime completedAt;
  final List<DraftPhoto> photos;
  final int cashVnd;
  final String? transferPhotoId;
  final Set<String> sentPhotoIds;
  DateTime? rejectedAt;

  Map<String, dynamic> toJson() => {
    'orderId': orderId,
    'completionId': completionId,
    'completedAt': completedAt.toUtc().toIso8601String(),
    'photos': [for (final photo in photos) photo.toJson()],
    'method': method,
    'cashVnd': cashVnd,
    'note': note,
    'transferPhotoId': transferPhotoId,
    'sent': sentPhotoIds.toList(),
    'rejectedAt': rejectedAt?.toUtc().toIso8601String(),
  };

  Map<String, dynamic> get completeBody => {
    'id': completionId,
    'completedAt': completedAt.toUtc().toIso8601String(),
    'photoIds': [
      for (final photo in photos)
        if (photo.slot != PhotoSlot.transfer) photo.id,
    ],
    'method': method,
    'cashVnd': cashVnd,
    'note': note,
    'transferPhotoId': ?transferPhotoId,
  };
}

/// Máy chủ không nhận bản hoàn thành (đơn bị lấy lại, hủy...).
class CompletionRejection {
  const CompletionRejection({required this.orderId, required this.code, required this.message});
  final String orderId, code, message;
}

/// Hàng chờ hoàn thành đơn: gửi tuần tự, mất mạng thì giữ và thử lại như `RunQueue`.
class CompletionQueue {
  CompletionQueue({
    required this.api,
    required this.box,
    required this.token,
    this.retryDelay = const Duration(seconds: 30),
    DateTime Function()? now,
  }) : _now = now ?? (() => DateTime.now().toUtc());

  /// Ảnh của bản bị từ chối giữ trên máy 7 ngày để đối chiếu (spec US1 kịch bản 9).
  static const keepRejected = Duration(days: 7);

  final ApiClient api;
  final Box<dynamic> box;
  final String? Function() token;
  final Duration retryDelay;
  final DateTime Function() _now;
  void Function(List<CompletionRejection>)? onRejected;
  void Function()? onSynced;
  bool _syncing = false;
  Timer? _retryTimer;

  List<CompletionSubmission> _read(String key) => [
    for (final item in box.get(key) as List? ?? []) CompletionSubmission.fromJson(Map<String, dynamic>.from(item as Map)),
  ];

  Future<void> _write(String key, List<CompletionSubmission> items) =>
      box.put(key, [for (final item in items) item.toJson()]);

  List<CompletionSubmission> get pending => _read('pending');

  /// Bản bị từ chối còn giữ ảnh.
  List<CompletionSubmission> get kept => _read('kept');

  bool hasPending(String orderId) => pending.any((item) => item.orderId == orderId);

  CompletionSubmission? submissionOf(String orderId) => pending.where((item) => item.orderId == orderId).firstOrNull;

  Future<void> add(CompletionSubmission submission) async {
    await _write('pending', [...pending.where((item) => item.orderId != submission.orderId), submission]);
    try {
      await sync();
    } on Exception {
      // Lỗi máy chủ tạm thời: giữ lại, hẹn thử sau.
    }
    _scheduleRetry();
  }

  /// Gửi lần lượt từng bản; trả các bản bị máy chủ từ chối.
  Future<List<CompletionRejection>> sync() async {
    await _write('kept', kept.where((item) => _now().difference(item.rejectedAt ?? _now()) < keepRejected).toList());
    if (_syncing || token() == null) return [];
    _syncing = true;
    final rejected = <CompletionRejection>[];
    var sent = false;
    try {
      for (final item in pending) {
        try {
          await _send(item);
          sent = true;
        } on ConnectionException {
          break;
        } on ApiException catch (error) {
          if (error.statusCode < 400 || error.statusCode >= 500) rethrow;
          if (error.code == 'ORDER_ALREADY_COMPLETED') {
            sent = true;
          } else {
            rejected.add(CompletionRejection(orderId: item.orderId, code: error.code, message: error.message));
            item.rejectedAt = _now();
            await _write('kept', [...kept, item]);
          }
        }
        await _write('pending', pending.where((other) => other.orderId != item.orderId).toList());
      }
    } finally {
      _syncing = false;
      _scheduleRetry();
    }
    if (rejected.isNotEmpty) onRejected?.call(rejected);
    if (sent) onSynced?.call();
    return rejected;
  }

  Future<void> _send(CompletionSubmission item) async {
    final path = '/me/orders/${Uri.encodeComponent(item.orderId)}';
    for (final photo in item.photos) {
      if (item.sentPhotoIds.contains(photo.id)) continue;
      await api.request('POST', '$path/photos', token: token(), body: photo.toUpload());
      item.sentPhotoIds.add(photo.id);
      await _write('pending', [
        for (final other in pending) other.orderId == item.orderId ? item : other,
      ]);
    }
    await api.request('POST', '$path/complete', token: token(), body: item.completeBody);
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

  Future<void> clear() async {
    dispose();
    await box.clear();
  }

  void dispose() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }
}
