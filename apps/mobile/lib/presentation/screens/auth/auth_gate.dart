import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Chặn các màn hình làm việc cho tới khi nhân viên đăng nhập.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.controller, required this.child});

  final SessionController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SessionGate(
      controller: controller,
      title: 'Sổ Giao Hàng',
      signedIn: (_) => child,
    );
  }
}
