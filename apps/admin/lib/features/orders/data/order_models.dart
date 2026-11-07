/// Một dòng hàng hóa của đơn.
class OrderLine {
  const OrderLine({required this.name, required this.unit, required this.quantity, this.note = ''});

  factory OrderLine.fromJson(Map<String, dynamic> json) => OrderLine(
    name: json['name'] as String,
    unit: json['unit'] as String,
    quantity: json['quantity'] as int,
    note: json['note'] as String? ?? '',
  );

  final String name;
  final String unit;
  final int quantity;
  final String note;

  Map<String, dynamic> toJson() => {'name': name, 'unit': unit, 'quantity': quantity, 'note': note};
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
  });

  factory OrderSummary.fromJson(Map<String, dynamic> json) => OrderSummary(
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

  bool get isCancelled => status == 'CANCELLED';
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
  });

  final Set<String> districts;
  final DateTime? from;
  final DateTime? to;
  final String? status;
  final String query;
  final OrderSort sort;
  final bool descending;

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
  }) {
    return OrderFilter(
      districts: districts ?? this.districts,
      from: clearDates ? null : from ?? this.from,
      to: clearDates ? null : to ?? this.to,
      status: clearStatus ? null : status ?? this.status,
      query: query ?? this.query,
      sort: sort ?? this.sort,
      descending: descending ?? this.descending,
    );
  }

  static String _day(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String toQueryString() {
    final parts = <String>[
      for (final district in districts) 'district=${Uri.encodeQueryComponent(district)}',
      if (from != null) 'from=${_day(from!)}',
      if (to != null) 'to=${_day(to!)}',
      if (status != null) 'status=$status',
      if (query.trim().isNotEmpty) 'q=${Uri.encodeQueryComponent(query.trim())}',
      if (sort != OrderSort.date) 'sort=${sort.name}',
      if (descending) 'order=desc',
    ];
    return parts.isEmpty ? '' : '?${parts.join('&')}';
  }
}
