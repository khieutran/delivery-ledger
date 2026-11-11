import 'package:flutter/foundation.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../assigned_orders/data/courier_order.dart';
import '../../../assigned_orders/data/ids.dart';
import '../../../assigned_orders/data/local_completions.dart';
import '../../../assigned_orders/data/photo_taker.dart';
import '../../data/completion_draft.dart';
import '../../data/completion_queue.dart';

/// Tài khoản công ty nhận chuyển khoản, để vẽ VietQR khi mất mạng.
class PaymentAccount {
  const PaymentAccount({required this.bankBin, required this.bankName, required this.account, required this.accountName});

  factory PaymentAccount.fromJson(Map<String, dynamic> json) => PaymentAccount(
    bankBin: json['bankBin'] as String,
    bankName: json['bankName'] as String? ?? '',
    account: json['bankAccount'] as String,
    accountName: json['bankAccountName'] as String? ?? '',
  );

  final String bankBin, bankName, account, accountName;

  Map<String, dynamic> toJson() => {
    'bankBin': bankBin,
    'bankName': bankName,
    'bankAccount': account,
    'bankAccountName': accountName,
  };
}

/// Hoàn thành đơn trên máy: chụp ảnh vào bản nháp, chọn thanh toán, xác nhận rồi gửi qua hàng chờ.
class CompletionController extends ChangeNotifier implements LocalCompletions {
  CompletionController({
    required this.drafts,
    required this.queue,
    required this.camera,
    required this.api,
    required this.token,
    DateTime Function()? now,
  }) : _now = now ?? (() => DateTime.now().toUtc());

  final CompletionDraftStore drafts;
  final CompletionQueue queue;
  final PhotoTaker camera;
  final ApiClient api;
  final String? Function() token;
  final DateTime Function() _now;

  CompletionDraft draftOf(String orderId) => drafts.get(orderId);

  /// Chụp một ô; trả false khi nhân viên tắt máy ảnh mà không chụp.
  Future<bool> takePhoto(String orderId, PhotoSlot slot) async {
    final taken = await camera.take();
    if (taken == null) return false;
    final photo = DraftPhoto(
      id: newUuid(),
      slot: slot,
      bytes: taken.bytes,
      takenAt: taken.takenAt,
      lat: taken.lat,
      lng: taken.lng,
      accuracy: taken.accuracy,
    );
    await drafts.save(draftOf(orderId).withPhoto(photo));
    notifyListeners();
    return true;
  }

  Future<void> removePhoto(String orderId, PhotoSlot slot) async {
    await drafts.save(draftOf(orderId).withoutPhoto(slot));
    notifyListeners();
  }

  /// Tài khoản nhận tiền: tải mới khi có mạng, không thì dùng bản đã lưu.
  PaymentAccount? get account {
    final raw = queue.box.get('account');
    return raw == null ? null : PaymentAccount.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<PaymentAccount?> loadAccount() async {
    try {
      final body = await api.request('GET', '/me/payment-account', token: token());
      if (body == null) {
        await queue.box.delete('account');
      } else {
        await queue.box.put('account', PaymentAccount.fromJson(Map<String, dynamic>.from(body as Map)).toJson());
      }
      notifyListeners();
    } on ConnectionException {
      // Mất mạng: dùng bản đã lưu.
    } on ApiException {
      // Lỗi máy chủ: dùng bản đã lưu.
    }
    return account;
  }

  /// Xác nhận hoàn thành: chuyển bản nháp vào hàng chờ, xóa nháp, thẻ đổi ngay sang Hoàn thành.
  Future<void> submit(CourierOrder order, {required String method, required int cashVnd, required String note}) async {
    final draft = draftOf(order.id);
    final transfer = method == 'TRANSFER' ? draft.photos[PhotoSlot.transfer] : null;
    final submission = CompletionSubmission(
      orderId: order.id,
      completionId: newUuid(),
      completedAt: _now(),
      photos: [...draft.reportPhotos, ?transfer],
      method: method,
      cashVnd: method == 'CASH' ? cashVnd : 0,
      note: note.trim(),
      transferPhotoId: transfer?.id,
    );
    await drafts.delete(order.id);
    notifyListeners();
    await queue.add(submission);
    notifyListeners();
  }

  @override
  String statusOf(String orderId, String status) => queue.hasPending(orderId) ? 'COMPLETED' : status;

  @override
  bool isUnsynced(String orderId) => queue.hasPending(orderId);

  @override
  DateTime? completedAt(String orderId) => queue.submissionOf(orderId)?.completedAt;

  @override
  bool reportReady(String orderId) => draftOf(orderId).reportReady;

  Future<void> clear() async {
    await drafts.clear();
    await queue.clear();
    notifyListeners();
  }
}
