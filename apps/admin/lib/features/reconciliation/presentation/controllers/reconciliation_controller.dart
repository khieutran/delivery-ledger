import 'package:flutter/foundation.dart';

import '../../../../shared/widgets/admin_panel.dart';
import '../../data/reconciliation_models.dart';
import '../../data/reconciliation_repository.dart';

/// Trạng thái tab Chờ đối soát: bộ lọc, các đơn, đơn đã tick và tổng do máy chủ cộng.
class ReconciliationController extends ChangeNotifier {
  ReconciliationController(this._repository);

  final ReconciliationRepository _repository;

  ReconFilter filter = const ReconFilter();
  List<ReconPerson> couriers = const [];
  List<ReconOrder> orders = const [];
  final Set<String> selected = {};
  ReconPreview? preview;
  bool loading = true;
  String? error;
  int _previewRun = 0;

  bool get allSelected => orders.isNotEmpty && orders.every((order) => selected.contains(order.id));

  Future<void> start() async {
    try {
      couriers = await _repository.couriers();
    } catch (_) {
      // Không có danh sách nhân viên thì vẫn xem được mọi đơn.
    }
    await load();
  }

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      orders = await _repository.openOrders(filter);
      selected.removeWhere((id) => !orders.any((order) => order.id == id));
    } catch (failure) {
      error = errorMessage(failure);
    }
    loading = false;
    notifyListeners();
    await _refreshPreview();
  }

  Future<void> setFilter(ReconFilter value) async {
    filter = value;
    await load();
  }

  Future<void> toggle(String id) async {
    if (!selected.remove(id)) selected.add(id);
    notifyListeners();
    await _refreshPreview();
  }

  Future<void> toggleAll() async {
    if (allSelected) {
      selected.clear();
    } else {
      selected.addAll(orders.map((order) => order.id));
    }
    notifyListeners();
    await _refreshPreview();
  }

  /// Hỏi máy chủ tổng của các đơn đang tick; bỏ kết quả cũ nếu tick tiếp trong lúc chờ.
  Future<void> _refreshPreview() async {
    final run = ++_previewRun;
    if (selected.isEmpty) {
      preview = null;
      notifyListeners();
      return;
    }
    try {
      final result = await _repository.preview(selected.toList());
      if (run != _previewRun) return;
      preview = result;
    } catch (failure) {
      if (run != _previewRun) return;
      preview = null;
      error = errorMessage(failure);
    }
    notifyListeners();
  }

  /// Tạo phiếu cho các đơn đang tick; xong thì tải lại danh sách (các đơn đó rời khỏi tab).
  Future<ReconTicket> create({required String id, required int receivedVnd, required String note}) async {
    final ticket = await _repository.create(
      id: id,
      orderIds: selected.toList(),
      receivedVnd: receivedVnd,
      note: note,
    );
    selected.clear();
    await load();
    return ticket;
  }
}
