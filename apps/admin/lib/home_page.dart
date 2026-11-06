import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Trang chủ quản lý. Phase này chỉ hiện trạng thái kết nối backend.
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.check});

  final HealthCheck check;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sổ Giao Hàng')),
      body: Center(child: ConnectionStatusView(check: check)),
    );
  }
}
