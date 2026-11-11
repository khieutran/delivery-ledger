/// Người trong phiếu, ca, đơn: chỉ id và tên.
class ReconPerson {
  const ReconPerson({required this.id, required this.fullName});

  factory ReconPerson.fromJson(Map<String, dynamic> json) =>
      ReconPerson(id: json['id'] as String, fullName: json['fullName'] as String);

  final String id;
  final String fullName;
}

DateTime _date(Object? value) => DateTime.parse(value as String);

/// Một đơn hoàn thành chờ đối soát (dòng của `GET /orders?status=COMPLETED&reconciled=false`).
class ReconOrder {
  const ReconOrder({
    required this.id,
    required this.code,
    required this.customerName,
    required this.ceremonyDate,
    required this.courier,
    required this.method,
    required this.cashVnd,
    required this.transferVnd,
    required this.wageVnd,
    required this.shiftId,
  });

  factory ReconOrder.fromJson(Map<String, dynamic> json) {
    final completion = json['completion'] as Map<String, dynamic>? ?? const {};
    final assignee = json['assignee'] as Map<String, dynamic>?;
    return ReconOrder(
      id: json['id'] as String,
      code: json['code'] as String,
      customerName: json['customerName'] as String,
      ceremonyDate: _date(json['ceremonyDate']),
      courier: assignee == null ? null : ReconPerson.fromJson(assignee),
      method: completion['method'] as String? ?? 'NONE',
      cashVnd: completion['cashVnd'] as int? ?? 0,
      transferVnd: completion['transferVnd'] as int? ?? 0,
      wageVnd: json['wageVnd'] as int? ?? 0,
      shiftId: json['shiftId'] as String?,
    );
  }

  final String id;
  final String code;
  final String customerName;
  final DateTime ceremonyDate;
  final ReconPerson? courier;

  /// CASH, TRANSFER hoặc NONE.
  final String method;
  final int cashVnd;
  final int transferVnd;
  final int wageVnd;

  /// Ca chứa đơn; null khi nhân viên chưa chốt ca.
  final String? shiftId;
}

/// Tổng các đơn đã tick, do máy chủ cộng (`POST /reconciliations/preview`).
class ReconPreview {
  const ReconPreview({
    required this.orderCount,
    required this.cashVnd,
    required this.transferCount,
    required this.transferVnd,
    required this.wageVnd,
    required this.dueVnd,
    required this.unshiftedCount,
  });

  factory ReconPreview.fromJson(Map<String, dynamic> json) => ReconPreview(
    orderCount: json['orderCount'] as int,
    cashVnd: json['cashVnd'] as int,
    transferCount: json['transferCount'] as int,
    transferVnd: json['transferVnd'] as int,
    wageVnd: json['wageVnd'] as int,
    dueVnd: json['dueVnd'] as int,
    unshiftedCount: json['unshiftedCount'] as int,
  );

  final int orderCount;
  final int cashVnd;
  final int transferCount;
  final int transferVnd;
  final int wageVnd;

  /// Tiền mặt − công; âm là công ty trả nhân viên.
  final int dueVnd;
  final int unshiftedCount;
}

/// Một đơn trong phiếu.
class TicketOrder {
  const TicketOrder({
    required this.id,
    required this.code,
    required this.customerName,
    required this.courier,
    required this.method,
    required this.cashVnd,
    required this.wageVnd,
  });

  factory TicketOrder.fromJson(Map<String, dynamic> json) => TicketOrder(
    id: json['id'] as String,
    code: json['code'] as String,
    customerName: json['customerName'] as String,
    courier: json['courier'] == null ? null : ReconPerson.fromJson(json['courier'] as Map<String, dynamic>),
    method: json['method'] as String,
    cashVnd: json['cashVnd'] as int,
    wageVnd: json['wageVnd'] as int,
  );

  final String id;
  final String code;
  final String customerName;
  final ReconPerson? courier;
  final String method;
  final int cashVnd;
  final int wageVnd;
}

/// Phiếu đối soát; [orders] chỉ có khi đọc chi tiết.
class ReconTicket {
  const ReconTicket({
    required this.id,
    required this.number,
    required this.createdAt,
    required this.createdBy,
    required this.orderCount,
    required this.cashVnd,
    required this.transferCount,
    required this.transferVnd,
    required this.wageVnd,
    required this.dueVnd,
    required this.receivedVnd,
    required this.note,
    this.orders = const [],
  });

  factory ReconTicket.fromJson(Map<String, dynamic> json) => ReconTicket(
    id: json['id'] as String,
    number: json['number'] as int,
    createdAt: _date(json['createdAt']),
    createdBy: ReconPerson.fromJson(json['createdBy'] as Map<String, dynamic>),
    orderCount: json['orderCount'] as int,
    cashVnd: json['cashVnd'] as int,
    transferCount: json['transferCount'] as int,
    transferVnd: json['transferVnd'] as int,
    wageVnd: json['wageVnd'] as int,
    dueVnd: json['dueVnd'] as int,
    receivedVnd: json['receivedVnd'] as int,
    note: json['note'] as String? ?? '',
    orders: [
      for (final order in json['orders'] as List<dynamic>? ?? const [])
        TicketOrder.fromJson(order as Map<String, dynamic>),
    ],
  );

  final String id;
  final int number;
  final DateTime createdAt;
  final ReconPerson createdBy;
  final int orderCount;
  final int cashVnd;
  final int transferCount;
  final int transferVnd;
  final int wageVnd;
  final int dueVnd;
  final int receivedVnd;
  final String note;
  final List<TicketOrder> orders;
}

/// Ca nhân viên đã chốt (`GET /shifts`).
class ShiftRow {
  const ShiftRow({
    required this.id,
    required this.courier,
    required this.closedAt,
    required this.orderCount,
    required this.cashVnd,
    required this.wageVnd,
    required this.dueVnd,
    required this.reconciled,
  });

  factory ShiftRow.fromJson(Map<String, dynamic> json) => ShiftRow(
    id: json['id'] as String,
    courier: ReconPerson.fromJson(json['courier'] as Map<String, dynamic>),
    closedAt: _date(json['closedAt']),
    orderCount: json['orderCount'] as int,
    cashVnd: json['cashVnd'] as int,
    wageVnd: json['wageVnd'] as int,
    dueVnd: json['dueVnd'] as int,
    reconciled: json['reconciled'] as bool,
  );

  final String id;
  final ReconPerson courier;
  final DateTime closedAt;
  final int orderCount;
  final int cashVnd;
  final int wageVnd;
  final int dueVnd;
  final bool reconciled;
}

/// Bộ lọc của trang Đối soát: nhân viên và khoảng ngày giao.
class ReconFilter {
  const ReconFilter({this.courierId, this.from, this.to});

  final String? courierId;
  final DateTime? from;
  final DateTime? to;
}
