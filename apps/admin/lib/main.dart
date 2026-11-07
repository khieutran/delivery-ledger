import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'app/app.dart';

void main() {
  final baseUrl = ApiConfig.resolve();
  final api = HttpApiClient(baseUrl: baseUrl);
  final session = SessionController(api: api, store: SecureSessionStore(), app: 'ADMIN_WEB')..start();

  runApp(
    AdminApp(
      session: session,
      api: api,
      check: HealthClient(baseUrl: baseUrl).check,
    ),
  );
}
