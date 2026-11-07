import 'package:so_giao_hang_core/so_giao_hang_core.dart';

class StaffMember {
  const StaffMember({
    required this.id,
    required this.fullName,
    required this.phone,
    required this.isActive,
  });

  factory StaffMember.fromJson(Map<String, dynamic> json) => StaffMember(
        id: json['id'] as String,
        fullName: json['fullName'] as String,
        phone: json['phone'] as String,
        isActive: json['isActive'] as bool,
      );

  final String id;
  final String fullName;
  final String phone;
  final bool isActive;
}

class CreatedStaff {
  const CreatedStaff({required this.member, required this.temporaryPassword});

  final StaffMember member;
  final String temporaryPassword;
}

class StaffRepository {
  StaffRepository({required ApiClient api, required String? Function() token})
      : _api = api,
        _token = token;

  final ApiClient _api;
  final String? Function() _token;

  Future<List<StaffMember>> list() async {
    final result = await _api.request('GET', '/staff', token: _token()) as List<dynamic>;
    return result.map((item) => StaffMember.fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<CreatedStaff> create(String fullName, String phone) async {
    final result = await _api.request(
      'POST',
      '/staff',
      token: _token(),
      body: {'fullName': fullName, 'phone': phone},
    ) as Map<String, dynamic>;
    return CreatedStaff(
      member: StaffMember.fromJson(result['user'] as Map<String, dynamic>),
      temporaryPassword: result['temporaryPassword'] as String,
    );
  }

  Future<void> update(String id, String fullName, String phone) async {
    await _api.request(
      'PATCH',
      '/staff/$id',
      token: _token(),
      body: {'fullName': fullName, 'phone': phone},
    );
  }

  Future<void> lock(String id) async {
    await _api.request('POST', '/staff/$id/lock', token: _token());
  }

  Future<void> unlock(String id) async {
    await _api.request('POST', '/staff/$id/unlock', token: _token());
  }

  Future<String> resetPassword(String id) async {
    final result = await _api.request(
      'POST',
      '/staff/$id/reset-password',
      token: _token(),
    ) as Map<String, dynamic>;
    return result['temporaryPassword'] as String;
  }
}
