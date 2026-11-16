import 'dart:typed_data';

import 'package:so_giao_hang_admin/features/orders/data/assignment_repository.dart';
import 'package:so_giao_hang_admin/features/orders/data/order_models.dart';
import 'package:so_giao_hang_admin/features/orders/data/orders_repository.dart';

OrderSummary sampleOrder({
  String id = 'o1',
  String code = 'DH000001',
  String name = 'chị Lan',
  String district = 'Quận 1',
  DateTime? date,
  String? time = '09:00',
  int price = 1990000,
  int deposit = 500000,
  String status = 'NEW',
  OrderPerson? assignee,
  int failedContactCount = 0,
  List<OrderEvent> events = const [],
  OrderReturn? returned,
  String? late,
  int? arrivedLateMinutes,
  OrderRun? run,
}) {
  return OrderSummary(
    id: id,
    code: code,
    customerName: name,
    phones: const ['0900000101'],
    district: district,
    address: '12 Đường Mẫu',
    ceremonyDate: date ?? DateTime(2026, 11, 8),
    ceremonyTime: time,
    packageName: 'Gói 2',
    priceVnd: price,
    templateName: 'Nhà mới',
    depositVnd: deposit,
    note: '',
    status: status,
    assignee: assignee,
    failedContactCount: failedContactCount,
    events: events,
    returned: returned,
    late: late,
    arrivedLateMinutes: arrivedLateMinutes,
    run: run,
  );
}

const courierLan = Assignee(id: 'c1', fullName: 'Lê Thị Lan', phone: '0900000201', orderCount: 3);
const courierMinh = Assignee(id: 'c2', fullName: 'Trần Văn Minh', phone: '0900000202', orderCount: 0);

/// Chia đơn giả, ghi lại các lần gọi.
class FakeAssignment implements AssignmentRepository {
  List<Assignee> people = [courierLan, courierMinh];
  final assigneeDates = <List<DateTime>>[];
  final assigneeOrderIds = <List<String>>[];
  final assigned = <({List<String> ids, String to})>[];
  final unassigned = <List<String>>[];
  AssignResult nextResult = const AssignResult(assigned: [], unchanged: [], skipped: []);
  Object? failure;

  /// Lỗi chỉ khi chia (danh sách vẫn tải được).
  Object? assignFailure;

  @override
  Future<List<Assignee>> assignees(List<DateTime> dates, {List<String> orderIds = const []}) async {
    assigneeDates.add(dates);
    assigneeOrderIds.add(orderIds);
    if (failure != null) throw failure!;
    return people;
  }

  @override
  Future<AssignResult> assign(List<String> orderIds, String assigneeId) async {
    assigned.add((ids: orderIds, to: assigneeId));
    if (failure != null) throw failure!;
    if (assignFailure != null) throw assignFailure!;
    return nextResult.assigned.isEmpty && nextResult.skipped.isEmpty
        ? AssignResult(assigned: orderIds, unchanged: const [], skipped: const [])
        : nextResult;
  }

  @override
  Future<UnassignResult> unassign(List<String> orderIds) async {
    unassigned.add(orderIds);
    return UnassignResult(unassigned: orderIds, skipped: const []);
  }
}

/// Kho đơn giả, ghi lại bộ lọc đã dùng.
class FakeOrders implements OrdersRepository {
  List<OrderSummary> orders = [
    sampleOrder(),
    sampleOrder(id: 'o2', code: 'DH000002', name: 'anh Minh', district: 'Thủ Đức', price: 999000, deposit: 0),
    sampleOrder(id: 'o3', code: 'DH000003', name: 'chị Hồng', district: 'Thủ Đức', price: 2450000, status: 'CANCELLED'),
  ];
  Object? failure;

  /// Lỗi khi lưu đơn đã có (ví dụ `SCHEDULE_CONFLICT`, specs/014 US3).
  Object? updateFailure;
  final filters = <OrderFilter>[];

  @override
  Future<Uint8List> completionPhoto(String id) async => Uint8List(0);

  @override
  Future<OrderPage> list(OrderFilter filter) async {
    filters.add(filter);
    if (failure != null) throw failure!;
    final items = orders.where((order) => filter.districts.isEmpty || filter.districts.contains(order.district));
    final counts = <String, int>{};
    for (final order in orders) {
      counts[order.district] = (counts[order.district] ?? 0) + 1;
    }
    return OrderPage(items: items.toList(), districtCounts: counts);
  }

  @override
  Future<OrderSummary> get(String id) async => orders.firstWhere((order) => order.id == id);

  /// Chỉ số dòng máy chủ coi là trùng.
  List<int> serverDuplicates = [];
  final imported = <Map<String, dynamic>>[];

  @override
  Future<List<int>> checkDuplicates(List<({String phone, DateTime date})> rows) async => serverDuplicates;

  @override
  Future<int> importOrders({
    required String fileName,
    required int rowCount,
    required List<Map<String, dynamic>> rows,
  }) async {
    imported.add({'fileName': fileName, 'rowCount': rowCount, 'rows': rows});
    return rows.length;
  }

  final created = <Map<String, dynamic>>[];
  final updated = <String, Map<String, dynamic>>{};
  final cancelled = <String>[];

  @override
  Future<OrderSummary> create(Map<String, dynamic> input) async {
    created.add(input);
    return sampleOrder(id: 'new', code: 'DH000099');
  }

  @override
  Future<OrderSummary> update(String id, Map<String, dynamic> changes) async {
    updated[id] = changes;
    if (updateFailure != null) throw updateFailure!;
    return orders.firstWhere((order) => order.id == id);
  }

  @override
  Future<OrderSummary> cancel(String id) async {
    cancelled.add(id);
    return sampleOrder(id: id, status: 'CANCELLED');
  }

  @override
  Future<dynamic> call(String method, String path, [Object? body]) => throw UnimplementedError();
}
