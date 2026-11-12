import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Thông tin công ty và ngưỡng cảnh báo sát giờ.
class CompanySettings {
  const CompanySettings({
    required this.name,
    required this.address,
    required this.nearMinutes,
    this.lateMinutes = 30,
    this.bankBin = '',
    this.bankAccount = '',
    this.bankAccountName = '',
    this.updatedAt,
    this.updatedBy,
  });

  factory CompanySettings.fromJson(Map<String, dynamic> json) => CompanySettings(
    name: json['name'] as String? ?? '',
    address: json['address'] as String? ?? '',
    nearMinutes: json['nearMinutes'] as int,
    lateMinutes: json['lateMinutes'] as int? ?? 30,
    bankBin: json['bankBin'] as String? ?? '',
    bankAccount: json['bankAccount'] as String? ?? '',
    bankAccountName: json['bankAccountName'] as String? ?? '',
    updatedAt: json['updatedAt'] == null ? null : DateTime.parse(json['updatedAt'] as String),
    updatedBy: (json['updatedBy'] as Map<String, dynamic>?)?['fullName'] as String?,
  );

  final String name;
  final String address;
  final int nearMinutes;

  /// Cảnh báo trễ trước giờ hẹn bao nhiêu phút (Phase 5).
  final int lateMinutes;

  /// Tài khoản nhận chuyển khoản (Phase 6); ba chuỗi rỗng là chưa cài.
  final String bankBin;
  final String bankAccount;
  final String bankAccountName;
  final DateTime? updatedAt;
  final String? updatedBy;
}

/// Đọc và lưu cài đặt công ty trên máy chủ.
class SettingsRepository {
  SettingsRepository({required ApiClient api, required String? Function() token}) : _api = api, _token = token;

  final ApiClient _api;
  final String? Function() _token;

  Future<CompanySettings> get() async =>
      CompanySettings.fromJson(await _api.request('GET', '/settings', token: _token()) as Map<String, dynamic>);

  Future<CompanySettings> save({
    required String name,
    required String address,
    required int nearMinutes,
    required int lateMinutes,
    ({String bin, String account, String name})? bank,
  }) async =>
      CompanySettings.fromJson(
        await _api.request(
              'PUT',
              '/settings',
              token: _token(),
              body: {
              'name': name,
              'address': address,
              'nearMinutes': nearMinutes,
              'lateMinutes': lateMinutes,
              if (bank != null) ...{'bankBin': bank.bin, 'bankAccount': bank.account, 'bankAccountName': bank.name},
            },
            )
            as Map<String, dynamic>,
      );
}
