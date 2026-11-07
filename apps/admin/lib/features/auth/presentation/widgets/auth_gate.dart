import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../screens/login_page.dart';

const _title = 'Sổ Giao Hàng';

/// Chưa đăng nhập thì hiện màn đăng nhập, đã đăng nhập thì dựng [home].
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, required this.controller, required this.home});

  final SessionController controller;
  final WidgetBuilder home;

  @override
  Widget build(BuildContext context) {
    return SessionGate(
      controller: controller,
      title: _title,
      signedOut: (_) => LoginPage(controller: controller, title: _title),
      signedIn: home,
    );
  }
}
