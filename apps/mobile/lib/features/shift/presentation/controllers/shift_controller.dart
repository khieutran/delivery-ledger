import 'package:flutter/foundation.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../assigned_orders/data/ids.dart';
import '../../data/shift_repository.dart';

/// Ca làm trên app: tải ca đang mở và lịch sử, chốt ca khi đủ điều kiện (specs/011 R3).
/// Mọi số tiền do máy chủ tính; đơn chưa gửi chỉ liệt kê, không cộng vào tổng.
class ShiftController extends ChangeNotifier {
  ShiftController({required this.repository, required this.pendingCompletions, required this.openOrders});

  final ShiftRepository repository;

  /// Mã các đơn đã bấm hoàn thành trên máy mà chưa gửi được.
  final List<String> Function() pendingCompletions;

  /// Số đơn còn trên tab Đang giao (chưa hoàn thành) theo trạng thái trên máy.
  final int Function() openOrders;

  OpenShift? open;
  List<ClosedShift> history = [];
  bool loading = false;
  bool closing = false;
  String? error;

  /// Mã ca của lần bấm đang gửi; gửi lại khi mạng chập chờn không tạo ca thứ hai.
  String? _closingId;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      open = await repository.current();
      history = await repository.history();
    } on ConnectionException {
      error = 'Chưa có mạng. Cần có mạng để xem và chốt ca.';
    } on ApiException catch (exception) {
      error = exception.message;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  int get openCount {
    final server = open?.openCount ?? 0;
    final device = openOrders();
    return server > device ? server : device;
  }

  /// Lý do chưa chốt được ca; null khi chốt được.
  String? get blockedReason {
    if (open == null) return error ?? 'Đang tải ca làm';
    if (openCount > 0) return 'Còn $openCount đơn đang giao, hoàn thành hết mới chốt được ca';
    final unsent = pendingCompletions().length;
    if (unsent > 0) return 'Còn $unsent đơn chưa gửi, cần có mạng để chốt ca';
    if (open!.orders.isEmpty) return 'Chưa có đơn hoàn thành';
    return null;
  }

  /// Chốt ca; trả ca đã chốt hoặc null khi lỗi (lỗi ở [error]).
  Future<ClosedShift?> close() async {
    if (blockedReason != null || closing) return null;
    closing = true;
    error = null;
    _closingId ??= newUuid();
    notifyListeners();
    try {
      final shift = await repository.close(_closingId!);
      _closingId = null;
      await load();
      return shift;
    } on ConnectionException {
      error = 'Chưa có mạng. Thử chốt ca lại khi có mạng.';
    } on ApiException catch (exception) {
      error = exception.message;
      _closingId = null;
      await load();
    } finally {
      closing = false;
      notifyListeners();
    }
    return null;
  }
}
