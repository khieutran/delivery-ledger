import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Trang chủ quản lý.
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.check,
    required this.userName,
    required this.onLogout,
  });

  final HealthCheck check;
  final String userName;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sổ Giao Hàng'),
        actions: [
          Center(child: Text(userName)),
          IconButton(
            tooltip: 'Đăng xuất',
            icon: const Icon(Icons.logout),
            onPressed: onLogout,
          ),
        ],
      ),
      body: Center(child: ConnectionStatusView(check: check)),
    );
  }
}
