import 'dart:async';
import 'dart:math';

import 'package:hive/hive.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class PendingContact {
  PendingContact.fromJson(Map<String, dynamic> json)
    : clientId = json['clientId'] as String,
      orderId = json['orderId'] as String,
      result = json['result'] as String,
      phone = json['phone'] as String,
      note = json['note'] as String? ?? '',
      recordedAt = json['recordedAt'] as String,
      attempts = (json['attempts'] as num? ?? 0).toInt();

  final String clientId, orderId, result, phone, note, recordedAt;
  final int attempts;
  Map<String, dynamic> toJson() => {
    'clientId': clientId,
    'orderId': orderId,
    'result': result,
    'phone': phone,
    'note': note,
    'recordedAt': recordedAt,
    'attempts': attempts,
  };
}

class ContactQueue {
  ContactQueue({
    required this.api,
    required this.box,
    required this.token,
    this.retryDelay = const Duration(seconds: 30),
  });
  final ApiClient api;
  final Box<dynamic> box;
  final String? Function() token;
  final Duration retryDelay;
  void Function(List<String>)? onRejected;
  void Function()? onSynced;
  bool _syncing = false;
  Timer? _retryTimer;

  List<PendingContact> get pending => (box.get('items') as List? ?? [])
      .map((item) => PendingContact.fromJson(Map<String, dynamic>.from(item as Map)))
      .toList();
  bool hasPending(String orderId) => pending.any((item) => item.orderId == orderId);

  Future<List<String>> record({
    required String orderId,
    required String result,
    required String phone,
    String note = '',
  }) async {
    if (result != 'REACHED' && result != 'NOT_REACHED') throw ArgumentError.value(result, 'result');
    if (note.length > 500) throw ArgumentError.value(note, 'note');
    final contact = PendingContact.fromJson({
      'clientId': _uuid(),
      'orderId': orderId,
      'result': result,
      'phone': phone,
      'note': note,
      'recordedAt': DateTime.now().toUtc().toIso8601String(),
      'attempts': 0,
    });
    await _save([...pending, contact]);
    final rejected = await sync();
    _scheduleRetry();
    return rejected;
  }

  /// Trả ID đơn bị từ chối do đã hủy hoặc không còn thuộc nhân viên.
  Future<List<String>> sync() async {
    if (_syncing) return [];
    if (token() == null) return [];
    _syncing = true;
    final rejected = <String>[];
    var synced = false;
    try {
      for (final item in pending) {
        try {
          await api.request(
            'POST',
            '/me/orders/${Uri.encodeComponent(item.orderId)}/contacts',
            token: token(),
            body: {
              'clientId': item.clientId,
              'result': item.result,
              'phone': item.phone,
              'note': item.note,
              'recordedAt': item.recordedAt,
            },
          );
          await _remove(item.clientId);
          synced = true;
        } on ApiException catch (error) {
          if (error.statusCode == 404 || error.statusCode == 409) {
            rejected.add(item.orderId);
            await _remove(item.clientId);
          } else {
            rethrow;
          }
        } on ConnectionException {
          await _save(
            pending
                .map(
                  (entry) => entry.clientId == item.clientId
                      ? PendingContact.fromJson({...entry.toJson(), 'attempts': entry.attempts + 1})
                      : entry,
                )
                .toList(),
          );
          break;
        }
      }
    } finally {
      _syncing = false;
      _scheduleRetry();
    }
    if (rejected.isNotEmpty) onRejected?.call(rejected);
    if (synced) onSynced?.call();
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

  Future<void> _remove(String id) => _save(pending.where((item) => item.clientId != id).toList());
  Future<void> _save(List<PendingContact> items) => box.put('items', items.map((item) => item.toJson()).toList());
  Future<void> clear() async {
    _retryTimer?.cancel();
    _retryTimer = null;
    await box.clear();
  }

  void dispose() {
    _retryTimer?.cancel();
    _retryTimer = null;
  }

  String _uuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
