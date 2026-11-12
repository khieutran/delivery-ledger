import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Một mức trong bảng giá công giao; [createdBy] null với mức mặc định.
class WageRateEntry {
  const WageRateEntry({
    required this.id,
    required this.firstOrderVnd,
    required this.nextOrderVnd,
    required this.freeMeters,
    required this.perKmVnd,
    required this.effectiveFrom,
    this.createdBy,
  });

  factory WageRateEntry.fromJson(Map<String, dynamic> json) => WageRateEntry(
    id: json['id'] as String,
    firstOrderVnd: json['firstOrderVnd'] as int,
    nextOrderVnd: json['nextOrderVnd'] as int,
    freeMeters: json['freeMeters'] as int,
    perKmVnd: json['perKmVnd'] as int,
    effectiveFrom: DateTime.parse(json['effectiveFrom'] as String),
    createdBy: (json['createdBy'] as Map<String, dynamic>?)?['fullName'] as String?,
  );

  final String id;
  final int firstOrderVnd;
  final int nextOrderVnd;
  final int freeMeters;
  final int perKmVnd;
  final DateTime effectiveFrom;
  final String? createdBy;
}

/// Mức đang áp dụng hôm nay và lịch sử (ngày hiệu lực mới nhất trước).
class WageRates {
  const WageRates({required this.current, required this.history});

  final WageRateEntry? current;
  final List<WageRateEntry> history;
}

/// Đọc và thêm mức giá công giao (`/wage-rates`). Không sửa, không xóa mức cũ.
class WageRatesRepository {
  WageRatesRepository({required ApiClient api, required String? Function() token}) : _api = api, _token = token;

  final ApiClient _api;
  final String? Function() _token;

  Future<WageRates> get() async {
    final json = await _api.request('GET', '/wage-rates', token: _token()) as Map<String, dynamic>;
    return WageRates(
      current: json['current'] == null ? null : WageRateEntry.fromJson(json['current'] as Map<String, dynamic>),
      history: [
        for (final item in json['history'] as List<dynamic>) WageRateEntry.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  Future<WageRateEntry> create({
    required int firstOrderVnd,
    required int nextOrderVnd,
    required int freeMeters,
    required int perKmVnd,
    required DateTime effectiveFrom,
  }) async {
    String two(int value) => value.toString().padLeft(2, '0');
    final day = '${effectiveFrom.year}-${two(effectiveFrom.month)}-${two(effectiveFrom.day)}';
    return WageRateEntry.fromJson(
      await _api.request(
            'POST',
            '/wage-rates',
            token: _token(),
            body: {
              'firstOrderVnd': firstOrderVnd,
              'nextOrderVnd': nextOrderVnd,
              'freeMeters': freeMeters,
              'perKmVnd': perKmVnd,
              'effectiveFrom': day,
            },
          )
          as Map<String, dynamic>,
    );
  }
}
