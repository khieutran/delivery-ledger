import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../home/presentation/screens/home_page.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.controller, required this.check});

  final SessionController controller;
  final HealthCheck check;

  @override
  Widget build(BuildContext context) {
    return SessionGate(
      controller: controller,
      title: 'Sổ Giao Hàng',
      signedIn: (context) => HomePage(
        check: check,
        userName: controller.user?.fullName ?? '',
        onProfile: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ProfileScreen(controller: controller)),
        ),
        onLogout: controller.logout,
      ),
    );
  }
}
