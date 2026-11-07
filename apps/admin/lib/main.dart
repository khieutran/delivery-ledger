import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'app/app.dart';

void main() {
  final baseUrl = ApiConfig.resolve();
  final session = SessionController(
    api: HttpApiClient(baseUrl: baseUrl),
    store: SecureSessionStore(),
    app: 'ADMIN_WEB',
  )..start();

  runApp(AdminApp(session: session, check: HealthClient(baseUrl: baseUrl).check));
}
