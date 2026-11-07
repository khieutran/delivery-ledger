import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Trang chủ quản lý.
class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.check,
    required this.userName,
    required this.onStaff,
    required this.onProfile,
    required this.onLogout,
  });

  final HealthCheck check;
  final String userName;
  final VoidCallback onStaff;
  final VoidCallback onProfile;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sổ Giao Hàng'),
        actions: [
          TextButton(onPressed: onStaff, child: const Text('Nhân viên')),
          Center(child: Text(userName)),
          IconButton(
            tooltip: 'Hồ sơ',
            icon: const Icon(Icons.person_outline),
            onPressed: onProfile,
          ),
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
