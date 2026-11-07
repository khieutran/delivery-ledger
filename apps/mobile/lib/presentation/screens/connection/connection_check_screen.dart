import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Màn hình kiểm tra kết nối tới backend.
class ConnectionCheckScreen extends StatelessWidget {
  ConnectionCheckScreen({super.key, HealthCheck? check})
      : check = check ?? HealthClient(baseUrl: ApiConfig.resolve()).check;

  final HealthCheck check;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kiểm tra kết nối')),
      body: Center(child: ConnectionStatusView(check: check)),
    );
  }
}
