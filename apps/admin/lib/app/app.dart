import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../features/auth/presentation/widgets/auth_gate.dart';
import '../features/staff/data/staff_repository.dart';

class AdminApp extends StatelessWidget {
  const AdminApp({
    super.key,
    required this.session,
    required this.check,
    required this.staffRepository,
  });

  final SessionController session;
  final HealthCheck check;
  final StaffRepository staffRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sổ Giao Hàng',
      debugShowCheckedModeBanner: false,
      home: AuthGate(controller: session, check: check, staffRepository: staffRepository),
    );
  }
}
