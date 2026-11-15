/// Một dòng hàng hóa của đơn.
/// Món của đơn so với hàng chuẩn của gói (specs/013 FR-004): thêm, hoặc cùng tên mà khác số lượng/đơn vị.
enum ItemChange { added, changed }

class OrderLine {
  const OrderLine({
    required this.name,
    required this.unit,
    required this.quantity,
    this.note = '',
    this.change,
    this.fromQuantity,
    this.fromUnit,
  });

  factory OrderLine.fromJson(Map<String, dynamic> json) => OrderLine(
    name: json['name'] as String,
    unit: json['unit'] as String,
    quantity: json['quantity'] as int,
    note: json['note'] as String? ?? '',
    change: switch (json['change']) {
      'ADDED' => ItemChange.added,
      'CHANGED' => ItemChange.changed,
      _ => null,
    },
    fromQuantity: (json['fromQuantity'] as num?)?.toInt(),
    fromUnit: json['fromUnit'] as String?,
  );

  final String name;
  final String unit;
  final int quantity;
  final String note;
  final ItemChange? change;
  final int? fromQuantity;
  final String? fromUnit;

  Map<String, dynamic> toJson() => {'name': name, 'unit': unit, 'quantity': quantity, 'note': note};
}

/// So sánh hàng hóa của đơn với bản chụp hàng chuẩn của gói (máy chủ tính, contracts/api.md).
class OrderItemDiff {
  const OrderItemDiff({
    required this.standardPackageName,
    required this.standardPriceVnd,
    required this.standardItems,
    required this.removedItems,
    required this.added,
    required this.removed,
    required this.changed,
    required this.matchesStandard,
  });

  static OrderItemDiff? maybe(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    List<OrderLine> lines(Object? list) =>
        ((list as List<dynamic>?) ?? const []).map((item) => OrderLine.fromJson(item as Map<String, dynamic>)).toList();
    return OrderItemDiff(
      standardPackageName: json['standardPackageName'] as String,
      standardPriceVnd: (json['standardPriceVnd'] as num).toInt(),
      standardItems: lines(json['standardItems']),
      removedItems: lines(json['removedItems']),
      added: (json['added'] as num).toInt(),
      removed: (json['removed'] as num).toInt(),
      changed: (json['changed'] as num).toInt(),
      matchesStandard: json['matchesStandard'] as bool,
    );
  }

  final String standardPackageName;
  final int standardPriceVnd;
  final List<OrderLine> standardItems;
  final List<OrderLine> removedItems;
  final int added;
  final int removed;
  final int changed;
  final bool matchesStandard;

  /// "Gói 1 · thêm 1, bớt 1, đổi 1" hoặc "Đúng chuẩn Gói 1 · 3 món" (contracts/ui.md).
  String get summary {
    if (matchesStandard) return 'Đúng chuẩn $standardPackageName · ${standardItems.length} món';
    final parts = [if (added > 0) 'thêm $added', if (removed > 0) 'bớt $removed', if (changed > 0) 'đổi $changed'];
    return '$standardPackageName · ${parts.join(', ')}';
  }
}

/// Một người trong đơn: người giữ đơn hoặc người làm một việc trong lịch sử.
class OrderPerson {
  const OrderPerson({required this.id, required this.fullName});

  factory OrderPerson.fromJson(Map<String, dynamic> json) =>
      OrderPerson(id: json['id'] as String, fullName: json['fullName'] as String);

  static OrderPerson? maybe(Object? json) => json == null ? null : OrderPerson.fromJson(json as Map<String, dynamic>);

  final String id;
  final String fullName;

  @override
  bool operator ==(Object other) => other is OrderPerson && other.id == id && other.fullName == fullName;

  @override
  int get hashCode => Object.hash(id, fullName);
}

/// Một dòng lịch sử đơn: chia, chia lại, bỏ chia, hủy, đổi thông tin, liên hệ.
class OrderEvent {
  const OrderEvent({
    required this.id,
    required this.type,
    required this.actor,
    required this.recordedAt,
    this.from,
    this.to,
    this.note = '',
    this.phone,
  });

  factory OrderEvent.fromJson(Map<String, dynamic> json) => OrderEvent(
    id: json['id'] as String,
    type: json['type'] as String,
    actor: OrderPerson.fromJson(json['actor'] as Map<String, dynamic>),
    from: OrderPerson.maybe(json['from']),
    to: OrderPerson.maybe(json['to']),
    note: json['note'] as String? ?? '',
    phone: json['phone'] as String?,
    recordedAt: DateTime.parse(json['recordedAt'] as String),
  );

  final String id;
  final String type;
  final OrderPerson actor;
  final OrderPerson? from;
  final OrderPerson? to;
  final String note;
  final String? phone;
  final DateTime recordedAt;
}

/// Lượt chạy đơn gần nhất (Phase 5): giờ xuất phát, giờ tới, km, ảnh.
class OrderRun {
  const OrderRun({
    required this.id,
    required this.startedAt,
    this.arrivedAt,
    this.gpsMeters,
    this.editedMeters,
    this.editReason = '',
    this.gpsState = 'OK',
    this.hasPhoto = false,
    this.photoTakenAt,
    this.photoLat,
    this.photoLng,
  });

  factory OrderRun.fromJson(Map<String, dynamic> json) => OrderRun(
    id: json['id'] as String,
    startedAt: DateTime.parse(json['startedAt'] as String),
    arrivedAt: json['arrivedAt'] == null ? null : DateTime.parse(json['arrivedAt'] as String),
    gpsMeters: (json['gpsMeters'] as num?)?.toInt(),
    editedMeters: (json['editedMeters'] as num?)?.toInt(),
    editReason: json['editReason'] as String? ?? '',
    gpsState: json['gpsState'] as String? ?? 'OK',
    hasPhoto: json['hasPhoto'] as bool? ?? false,
    photoTakenAt: json['photoTakenAt'] == null ? null : DateTime.parse(json['photoTakenAt'] as String),
    photoLat: (json['photoLat'] as num?)?.toDouble(),
    photoLng: (json['photoLng'] as num?)?.toDouble(),
  );

  static OrderRun? maybe(Object? json) => json == null ? null : OrderRun.fromJson(json as Map<String, dynamic>);

  final String id;
  final DateTime startedAt;
  final DateTime? arrivedAt;
  final int? gpsMeters, editedMeters;
  final String editReason, gpsState;
  final bool hasPhoto;
  final DateTime? photoTakenAt;
  final double? photoLat, photoLng;

  /// Km dùng về sau: số đã sửa nếu có, không thì số GPS.
  int? get meters => editedMeters ?? gpsMeters;
}

/// Dấu "Bị trả về": nhân viên đã từ chối đơn, chờ quản lý chia lại.
class OrderReturn {
  const OrderReturn({required this.by, required this.at, required this.reason});

  static OrderReturn? maybe(Object? json) {
    if (json == null) return null;
    final map = json as Map<String, dynamic>;
    return OrderReturn(
      by: OrderPerson.fromJson(map['by'] as Map<String, dynamic>),
      at: DateTime.parse(map['at'] as String),
      reason: map['reason'] as String? ?? '',
    );
  }

  final OrderPerson by;
  final DateTime at;
  final String reason;
}

class OrderSummary {
  const OrderSummary({
    required this.id,
    required this.code,
    required this.customerName,
    required this.phones,
    required this.district,
    required this.address,
    required this.ceremonyDate,
    required this.ceremonyTime,
    required this.packageName,
    required this.priceVnd,
    required this.templateName,
    required this.depositVnd,
    required this.note,
    required this.status,
    this.packageId,
    this.templateId,
    this.gifts = '',
    this.staffLabel = '',
    this.source = 'MANUAL',
    this.items = const [],
    this.assignee,
    this.failedContactCount = 0,
    this.events = const [],
    this.returned,
    this.late,
    this.arrivedLateMinutes,
    this.run,
    this.dueVnd,
    this.completion,
    this.wage,
    this.shiftClosedAt,
    this.reconciliationNumber,
    this.itemDiff,
  });

  factory OrderSummary.fromJson(Map<String, dynamic> json) => OrderSummary(
    itemDiff: OrderItemDiff.maybe(json['itemDiff']),
    id: json['id'] as String,
    code: json['code'] as String,
    customerName: json['customerName'] as String,
    phones: (json['phones'] as List<dynamic>).cast<String>(),
    district: json['district'] as String,
    address: json['address'] as String,
    ceremonyDate: DateTime.parse(json['ceremonyDate'] as String),
    ceremonyTime: json['ceremonyTime'] as String?,
    packageId: json['packageId'] as String?,
    packageName: json['packageName'] as String,
    priceVnd: json['priceVnd'] as int,
    templateId: json['templateId'] as String?,
    templateName: json['templateName'] as String? ?? '',
    depositVnd: json['depositVnd'] as int,
    gifts: json['gifts'] as String? ?? '',
    note: json['note'] as String? ?? '',
    staffLabel: json['staffLabel'] as String? ?? '',
    source: json['source'] as String? ?? 'MANUAL',
    status: json['status'] as String,
    items: ((json['items'] as List<dynamic>?) ?? const [])
        .map((item) => OrderLine.fromJson(item as Map<String, dynamic>))
        .toList(),
    assignee: OrderPerson.maybe(json['assignee']),
    failedContactCount: json['failedContactCount'] as int? ?? 0,
    returned: OrderReturn.maybe(json['returned']),
    late: json['late'] as String?,
    arrivedLateMinutes: (json['arrivedLateMinutes'] as num?)?.toInt(),
    run: OrderRun.maybe(json['run']),
    dueVnd: (json['dueVnd'] as num?)?.toInt(),
    completion: json['completion'] == null
        ? null
        : OrderCompletionView.fromJson(json['completion'] as Map<String, dynamic>),
    wage: json['wage'] == null ? null : OrderWageView.fromJson(json['wage'] as Map<String, dynamic>),
    shiftClosedAt: switch (json['shift']) {
      {'closedAt': final String at} => DateTime.parse(at),
      _ => null,
    },
    reconciliationNumber: switch (json['reconciliation']) {
      {'number': final int number} => number,
      _ => (json['reconciliationNumber'] as num?)?.toInt(),
    },
    events: ((json['events'] as List<dynamic>?) ?? const [])
        .map((event) => OrderEvent.fromJson(event as Map<String, dynamic>))
        .toList(),
  );

  final String id;
  final String code;
  final String customerName;
  final List<String> phones;
  final String district;
  final String address;
  final DateTime ceremonyDate;
  final String? ceremonyTime;
  final String? packageId;
  final String packageName;
  final int priceVnd;
  final String? templateId;
  final String templateName;
  final int depositVnd;
  final String gifts;
  final String note;
  final String staffLabel;
  final String source;
  final String status;
  final List<OrderLine> items;

  /// So sánh với hàng chuẩn của gói; `null` khi đơn cũ, không có gói, hoặc dòng danh sách.
  final OrderItemDiff? itemDiff;

  /// Nhân viên đang giữ đơn, null khi chưa chia.
  final OrderPerson? assignee;
  final int failedContactCount;

  /// Lịch sử, mới nhất trước. Chỉ có khi đọc một đơn.
  final List<OrderEvent> events;

  /// Có khi nhân viên vừa trả đơn về, mất khi chia lại hoặc hủy.
  final OrderReturn? returned;

  /// `SOON` (Sắp trễ), `LATE` (Trễ) hoặc null; máy chủ tính theo giờ hẹn và ngưỡng trễ.
  final String? late;

  /// Đơn đã tới sau giờ hẹn bao nhiêu phút; null khi đúng giờ hoặc chưa tới.
  final int? arrivedLateMinutes;

  /// Lượt chạy gần nhất (Phase 5).
  final OrderRun? run;

  /// Còn phải thu (giá − cọc) do máy chủ tính; bản hoàn thành khi đơn đã Hoàn thành (Phase 6).
  final int? dueVnd;
  final OrderCompletionView? completion;
  final OrderWageView? wage;

  /// Giờ nhân viên chốt ca chứa đơn; null khi chưa chốt.
  final DateTime? shiftClosedAt;

  /// Số phiếu đối soát chứa đơn; null khi chưa đối soát.
  final int? reconciliationNumber;

  bool get isCancelled => status == 'CANCELLED';

  /// Đơn đang trong tay một nhân viên.
  bool get isHeld => status == 'ASSIGNED' || status == 'CONTACTED' || status == 'ON_THE_WAY';
}

class OrderPage {
  const OrderPage({required this.items, required this.districtCounts});

  final List<OrderSummary> items;
  final Map<String, int> districtCounts;
}

enum OrderSort { date, district, price }

/// Bộ lọc của danh sách đơn.
class OrderFilter {
  const OrderFilter({
    this.districts = const {},
    this.from,
    this.to,
    this.status,
    this.query = '',
    this.sort = OrderSort.date,
    this.descending = false,
    this.assignee,
    this.returned = false,
  });

  final Set<String> districts;
  final DateTime? from;
  final DateTime? to;
  final String? status;
  final String query;
  final OrderSort sort;
  final bool descending;

  /// Id nhân viên giữ đơn, hoặc `none` cho đơn chưa chia.
  final String? assignee;

  /// Chỉ đơn bị nhân viên trả về chưa chia lại.
  final bool returned;

  OrderFilter copyWith({
    Set<String>? districts,
    DateTime? from,
    DateTime? to,
    bool clearDates = false,
    String? status,
    bool clearStatus = false,
    String? query,
    OrderSort? sort,
    bool? descending,
    String? assignee,
    bool clearAssignee = false,
    bool? returned,
  }) {
    return OrderFilter(
      districts: districts ?? this.districts,
      from: clearDates ? null : from ?? this.from,
      to: clearDates ? null : to ?? this.to,
      status: clearStatus ? null : status ?? this.status,
      query: query ?? this.query,
      sort: sort ?? this.sort,
      descending: descending ?? this.descending,
      assignee: clearAssignee ? null : assignee ?? this.assignee,
      returned: returned ?? this.returned,
    );
  }

  static String _day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String toQueryString() {
    final parts = <String>[
      for (final district in districts) 'district=${Uri.encodeQueryComponent(district)}',
      if (from != null) 'from=${_day(from!)}',
      if (to != null) 'to=${_day(to!)}',
      // Trễ là bộ lọc riêng của máy chủ, đặt chung hàng với trạng thái cho gọn.
      if (status == 'LATE') 'late=1' else if (status != null) 'status=$status',
      if (assignee != null) 'assignee=${Uri.encodeQueryComponent(assignee!)}',
      if (returned) 'returned=true',
      if (query.trim().isNotEmpty) 'q=${Uri.encodeQueryComponent(query.trim())}',
      if (sort != OrderSort.date) 'sort=${sort.name}',
      if (descending) 'order=desc',
    ];
    return parts.isEmpty ? '' : '?${parts.join('&')}';
  }
}

/// Một ảnh báo cáo hoặc ảnh chuyển khoản của bản hoàn thành.
class CompletionPhotoRef {
  const CompletionPhotoRef({required this.id, required this.kind, required this.takenAt});

  factory CompletionPhotoRef.fromJson(Map<String, dynamic> json) => CompletionPhotoRef(
    id: json['id'] as String,
    kind: json['kind'] as String,
    takenAt: DateTime.parse(json['takenAt'] as String),
  );

  final String id;
  final String kind;
  final DateTime takenAt;
}

/// Bản hoàn thành đơn như máy chủ trả về (specs/011 contracts/api.md).
class OrderCompletionView {
  const OrderCompletionView({
    required this.completedAt,
    required this.method,
    required this.cashVnd,
    required this.transferVnd,
    required this.note,
    required this.photos,
    this.reconciliationId,
  });

  factory OrderCompletionView.fromJson(Map<String, dynamic> json) => OrderCompletionView(
    completedAt: DateTime.parse(json['completedAt'] as String),
    method: json['method'] as String,
    cashVnd: (json['cashVnd'] as num).toInt(),
    transferVnd: (json['transferVnd'] as num? ?? 0).toInt(),
    note: json['note'] as String? ?? '',
    reconciliationId: json['reconciliationId'] as String?,
    photos: [
      for (final item in json['photos'] as List<dynamic>? ?? [])
        CompletionPhotoRef.fromJson(item as Map<String, dynamic>),
    ],
  );

  final DateTime completedAt;
  final String method;
  final int cashVnd, transferVnd;
  final String note;
  final String? reconciliationId;
  final List<CompletionPhotoRef> photos;
}

/// Công giao của đơn hoàn thành, kèm mức giá đã áp dụng (Phase 6).
class OrderWageView {
  const OrderWageView({
    required this.firstOfDay,
    required this.meters,
    required this.missingKm,
    required this.orderFeeVnd,
    required this.kmFeeVnd,
    required this.totalVnd,
    required this.note,
    required this.rate,
    this.shiftId,
  });

  factory OrderWageView.fromJson(Map<String, dynamic> json) {
    final rate = json['rate'] as Map<String, dynamic>?;
    return OrderWageView(
      firstOfDay: json['firstOfDay'] as bool,
      meters: (json['meters'] as num?)?.toInt(),
      missingKm: json['missingKm'] as bool? ?? false,
      orderFeeVnd: (json['orderFeeVnd'] as num).toInt(),
      kmFeeVnd: (json['kmFeeVnd'] as num).toInt(),
      totalVnd: (json['totalVnd'] as num).toInt(),
      note: json['note'] as String? ?? '',
      shiftId: json['shiftId'] as String?,
      rate: rate == null ? null : WageRateView.fromJson(rate),
    );
  }

  final bool firstOfDay, missingKm;
  final int? meters;
  final int orderFeeVnd, kmFeeVnd, totalVnd;
  final String note;
  final String? shiftId;
  final WageRateView? rate;
}

/// Một mức giá công giao.
class WageRateView {
  const WageRateView({
    required this.firstOrderVnd,
    required this.nextOrderVnd,
    required this.freeMeters,
    required this.perKmVnd,
    required this.effectiveFrom,
  });

  factory WageRateView.fromJson(Map<String, dynamic> json) => WageRateView(
    firstOrderVnd: (json['firstOrderVnd'] as num).toInt(),
    nextOrderVnd: (json['nextOrderVnd'] as num).toInt(),
    freeMeters: (json['freeMeters'] as num).toInt(),
    perKmVnd: (json['perKmVnd'] as num).toInt(),
    effectiveFrom: DateTime.parse(json['effectiveFrom'] as String),
  );

  final int firstOrderVnd, nextOrderVnd, freeMeters, perKmVnd;
  final DateTime effectiveFrom;
}
