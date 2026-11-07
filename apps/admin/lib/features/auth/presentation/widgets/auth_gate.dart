import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../screens/login_page.dart';
import '../../../home/presentation/screens/home_page.dart';
import '../../../staff/data/staff_repository.dart';
import '../../../staff/presentation/screens/staff_page.dart';

const _title = 'Sổ Giao Hàng';

class AuthGate extends StatelessWidget {
  const AuthGate({
    super.key,
    required this.controller,
    required this.check,
    required this.staffRepository,
  });

  final SessionController controller;
  final HealthCheck check;
  final StaffRepository staffRepository;

  @override
  Widget build(BuildContext context) {
    return SessionGate(
      controller: controller,
      title: _title,
      signedOut: (_) => LoginPage(controller: controller, title: _title),
      signedIn: (context) => HomePage(
        check: check,
        userName: controller.user?.fullName ?? '',
        onStaff: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => StaffPage(repository: staffRepository)),
        ),
        onProfile: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => ProfileScreen(controller: controller)),
        ),
        onLogout: controller.logout,
      ),
    );
  }
}
