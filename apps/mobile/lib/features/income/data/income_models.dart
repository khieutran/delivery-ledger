int _int(Object? value) => (value as num? ?? 0).toInt();

/// Một đơn hoàn thành trong ngày, công do máy chủ tính (specs/012 contracts/api.md).
class IncomeOrder {
  IncomeOrder.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      code = json['code'] as String? ?? '',
      customerName = json['customerName'] as String? ?? '',
      completedAt = json['completedAt'] == null ? null : DateTime.parse(json['completedAt'] as String),
      firstOfDay = json['firstOfDay'] as bool? ?? false,
      orderFeeVnd = _int(json['orderFeeVnd']),
      kmFeeVnd = _int(json['kmFeeVnd']),
      meters = (json['meters'] as num?)?.toInt(),
      wageVnd = _int(json['wageVnd']),
      closed = json['closed'] as bool? ?? false;

  final String id, code, customerName;
  final DateTime? completedAt;
  final bool firstOfDay;
  final int orderFeeVnd, kmFeeVnd, wageVnd;
  final int? meters;

  /// Đơn đã vào ca đã chốt.
  final bool closed;
}

/// Ca đã chốt, gọn cho tab Thu nhập.
class IncomeShift {
  IncomeShift.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      closedAt = DateTime.parse(json['closedAt'] as String),
      orderCount = _int(json['orderCount']),
      wageVnd = _int(json['wageVnd']),
      reconciled = json['reconciled'] as bool? ?? false;

  final String id;
  final DateTime closedAt;
  final int orderCount, wageVnd;
  final bool reconciled;
}

/// Thu nhập một ngày (`GET /me/income/day`).
class IncomeDay {
  IncomeDay.fromJson(Map<String, dynamic> json)
    : day = json['day'] as String,
      wageVnd = _int(json['wageVnd']),
      pending = json['pending'] as bool? ?? false,
      orders = [
        for (final item in json['orders'] as List? ?? []) IncomeOrder.fromJson(Map<String, dynamic>.from(item as Map)),
      ],
      shifts = [
        for (final item in json['shifts'] as List? ?? []) IncomeShift.fromJson(Map<String, dynamic>.from(item as Map)),
      ];

  final String day;
  final int wageVnd;
  final bool pending;
  final List<IncomeOrder> orders;
  final List<IncomeShift> shifts;
}

enum IncomeDayStatus { closed, pending }

/// Thu nhập một tháng (`GET /me/income/month`): chỉ đơn đã vào ca đã chốt; phần chờ chốt ca riêng.
class IncomeMonth {
  IncomeMonth.fromJson(Map<String, dynamic> json)
    : month = json['month'] as String,
      wageVnd = _int(json['wageVnd']),
      orderFeeVnd = _int(json['orderFeeVnd']),
      kmFeeVnd = _int(json['kmFeeVnd']),
      orderCount = _int(json['orderCount']),
      dayCount = _int(json['dayCount']),
      pendingOrders = _int((json['pending'] as Map?)?['orderCount']),
      pendingWageVnd = _int((json['pending'] as Map?)?['wageVnd']),
      days = {
        for (final item in json['days'] as List? ?? [])
          (item as Map)['day'] as String: item['status'] == 'CLOSED' ? IncomeDayStatus.closed : IncomeDayStatus.pending,
      },
      shifts = [
        for (final item in json['shifts'] as List? ?? []) IncomeShift.fromJson(Map<String, dynamic>.from(item as Map)),
      ];

  final String month;
  final int wageVnd, orderFeeVnd, kmFeeVnd, orderCount, dayCount, pendingOrders, pendingWageVnd;

  /// Trạng thái từng ngày có đơn, khóa `YYYY-MM-DD`.
  final Map<String, IncomeDayStatus> days;
  final List<IncomeShift> shifts;
}

/// Đơn đã bấm hoàn thành trên máy mà chưa gửi được: chưa có công từ máy chủ.
class UnsentIncome {
  const UnsentIncome({required this.code, required this.customerName});

  final String code, customerName;
}
