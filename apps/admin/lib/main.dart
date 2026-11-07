import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import 'home_page.dart';

void main() {
  runApp(const AdminApp());
}

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    final client = HealthClient(baseUrl: ApiConfig.resolve());
    return MaterialApp(
      title: 'Sổ Giao Hàng',
      debugShowCheckedModeBanner: false,
      home: HomePage(check: client.check),
    );
  }
}
