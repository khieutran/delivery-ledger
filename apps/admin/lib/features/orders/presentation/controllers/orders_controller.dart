import 'package:flutter/foundation.dart';

import '../../../../shared/widgets/admin_panel.dart';
import '../../data/order_models.dart';
import '../../data/orders_repository.dart';

/// Trạng thái màn danh sách đơn: bộ lọc, kết quả, đơn đang chọn.
class OrdersController extends ChangeNotifier {
  /// Mặc định chỉ xem đơn giao hôm nay; [today] để test cố định ngày.
  OrdersController(this._repository, {DateTime Function()? today}) : _clock = today ?? DateTime.now {
    _filter = OrderFilter(from: this.today, to: this.today);
  }

  final DateTime Function() _clock;

  /// Ngày hôm nay (0 giờ) theo đồng hồ của controller.
  DateTime get today {
    final now = _clock();
    return DateTime(now.year, now.month, now.day);
  }

  final OrdersRepository _repository;

  late OrderFilter _filter;
  OrderPage? _page;
  String? _error;
  bool _loading = false;
  final Set<String> _selected = {};
  int _pageIndex = 0;

  /// Số đơn mỗi trang của bảng.
  static const pageSize = 20;

  OrderFilter get filter => _filter;
  OrderPage? get page => _page;
  String? get error => _error;
  bool get loading => _loading;
  Set<String> get selected => Set.unmodifiable(_selected);

  int get pageIndex => _pageIndex;

  int get pageCount {
    final total = _page?.items.length ?? 0;
    return total == 0 ? 1 : (total + pageSize - 1) ~/ pageSize;
  }

  /// Các đơn của trang đang xem.
  List<OrderSummary> get visibleItems {
    final items = _page?.items ?? const <OrderSummary>[];
    final start = _pageIndex * pageSize;
    if (start >= items.length) return const [];
    return items.sublist(start, (start + pageSize).clamp(0, items.length));
  }

  void goToPage(int index) {
    final next = index.clamp(0, pageCount - 1);
    if (next == _pageIndex) return;
    _pageIndex = next;
    notifyListeners();
  }

  List<OrderSummary> get selectedOrders =>
      (_page?.items ?? const <OrderSummary>[]).where((order) => _selected.contains(order.id)).toList();

  int get selectedTotal => selectedOrders.fold(0, (sum, order) => sum + order.priceVnd);

  bool get allSelected {
    final items = _page?.items ?? const <OrderSummary>[];
    return items.isNotEmpty && items.every((order) => _selected.contains(order.id));
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _page = await _repository.list(_filter);
      _pageIndex = 0;
      final visible = _page!.items.map((order) => order.id).toSet();
      _selected.retainAll(visible);
    } on Exception catch (error) {
      _error = errorMessage(error);
    }
    _loading = false;
    notifyListeners();
  }

  Future<void> _apply(OrderFilter filter) {
    _filter = filter;
    return load();
  }

  /// Đang lọc khác mặc định (đơn hôm nay, mọi trạng thái, mọi người, mọi quận, không tìm kiếm).
  bool get hasCustomFilter =>
      _filter.status != null ||
      _filter.assignee != null ||
      _filter.returned ||
      _filter.districts.isNotEmpty ||
      _filter.query.trim().isNotEmpty ||
      _filter.from != today ||
      _filter.to != today;

  /// Về bộ lọc mặc định, giữ cách sắp xếp.
  Future<void> resetFilters() =>
      _apply(OrderFilter(from: today, to: today, sort: _filter.sort, descending: _filter.descending));

  Future<void> toggleDistrict(String district) {
    final districts = {..._filter.districts};
    districts.contains(district) ? districts.remove(district) : districts.add(district);
    return _apply(_filter.copyWith(districts: districts));
  }

  Future<void> clearDistricts() => _apply(_filter.copyWith(districts: {}));

  Future<void> setStatus(String? status) =>
      _apply(status == null ? _filter.copyWith(clearStatus: true) : _filter.copyWith(status: status));

  Future<void> setQuery(String query) => _apply(_filter.copyWith(query: query));

  Future<void> setDates(DateTime? from, DateTime? to) =>
      _apply(from == null ? _filter.copyWith(clearDates: true) : _filter.copyWith(from: from, to: to));

  Future<void> setSort(OrderSort sort, {required bool descending}) =>
      _apply(_filter.copyWith(sort: sort, descending: descending));

  /// Id nhân viên, `none` cho đơn chưa chia, null để bỏ lọc.
  Future<void> setAssignee(String? assignee) => _apply(
    assignee == null
        ? _filter.copyWith(clearAssignee: true, returned: false)
        : _filter.copyWith(assignee: assignee, returned: false),
  );

  /// Chỉ xem đơn bị nhân viên trả về; bỏ lọc theo người nhận vì đơn này chưa thuộc ai.
  Future<void> showReturned() => _apply(_filter.copyWith(clearAssignee: true, returned: true));

  void toggleSelected(String id) {
    _selected.contains(id) ? _selected.remove(id) : _selected.add(id);
    notifyListeners();
  }

  void clearSelection() {
    _selected.clear();
    notifyListeners();
  }

  void toggleAll() {
    final items = _page?.items ?? const <OrderSummary>[];
    if (allSelected) {
      _selected.clear();
    } else {
      _selected.addAll(items.map((order) => order.id));
    }
    notifyListeners();
  }
}
