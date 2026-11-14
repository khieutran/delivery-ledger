import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Gọi hai API thu nhập của nhân viên đang đăng nhập; trả nguyên JSON để còn lưu bản offline.
class IncomeRepository {
  IncomeRepository({required this.api, required this.token});

  final ApiClient api;
  final String? Function() token;

  Future<Map<String, dynamic>> day(String day) async =>
      Map<String, dynamic>.from(await api.request('GET', '/me/income/day?day=$day', token: token()) as Map);

  Future<Map<String, dynamic>> month(String month) async =>
      Map<String, dynamic>.from(await api.request('GET', '/me/income/month?month=$month', token: token()) as Map);
}
