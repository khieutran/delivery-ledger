import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../features/auth/presentation/widgets/auth_gate.dart';

class AdminApp extends StatelessWidget {
  const AdminApp({super.key, required this.session, required this.check});

  final SessionController session;
  final HealthCheck check;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sổ Giao Hàng',
      debugShowCheckedModeBanner: false,
      home: AuthGate(controller: session, check: check),
    );
  }
}
