import 'package:flutter/material.dart';

import 'login_screen.dart';
import 'session_controller.dart';

/// Chỉ dựng [signedIn] khi đã đăng nhập, còn lại hiện màn hình đăng nhập.
class SessionGate extends StatelessWidget {
  const SessionGate({
    super.key,
    required this.controller,
    required this.title,
    required this.signedIn,
  });

  final SessionController controller;
  final String title;
  final WidgetBuilder signedIn;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return switch (controller.status) {
          SessionStatus.unknown => const Scaffold(body: Center(child: CircularProgressIndicator())),
          SessionStatus.signedOut => LoginScreen(
              controller: controller,
              title: title,
              notice: controller.signedOutReason == SignedOutReason.sessionExpired
                  ? 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại'
                  : null,
            ),
          _ => signedIn(context),
        };
      },
    );
  }
}
