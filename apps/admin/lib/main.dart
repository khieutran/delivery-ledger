import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'auth_gate.dart';

void main() {
  final baseUrl = ApiConfig.resolve();
  final session = SessionController(
    api: HttpApiClient(baseUrl: baseUrl),
    store: SecureSessionStore(),
    app: 'ADMIN_WEB',
  )..start();

  runApp(AdminApp(session: session, check: HealthClient(baseUrl: baseUrl).check));
}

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
