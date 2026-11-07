import 'package:flutter/material.dart';

import 'change_password_screen.dart';
import 'login_screen.dart';
import 'session_controller.dart';
import 'session_watcher.dart';

/// Chỉ dựng [signedIn] khi đã đăng nhập, còn lại hiện màn hình đăng nhập.
class SessionGate extends StatefulWidget {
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
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_closeOpenScreens);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_closeOpenScreens);
    super.dispose();
  }

  /// Màn hình mở chồng nằm trên cổng này, nên phải đóng để lộ màn hình đăng nhập.
  void _closeOpenScreens() {
    if (widget.controller.status != SessionStatus.signedOut || !mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return switch (controller.status) {
          SessionStatus.unknown => const Scaffold(body: Center(child: CircularProgressIndicator())),
          SessionStatus.signedOut => LoginScreen(
              controller: controller,
              title: widget.title,
              notice: controller.signedOutReason == SignedOutReason.sessionExpired
                  ? 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại'
                  : null,
            ),
          SessionStatus.mustChangePassword => SessionWatcher(
              onRefresh: controller.refresh,
              child: ChangePasswordScreen(controller: controller, forced: true),
            ),
          SessionStatus.signedIn => SessionWatcher(
              onRefresh: controller.refresh,
              child: widget.signedIn(context),
            ),
        };
      },
    );
  }
}
