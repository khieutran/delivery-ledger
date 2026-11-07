import 'package:flutter/material.dart';

import '../intro/intro_overlay.dart';
import '../intro/intro_scene.dart';
import '../theme/app_palette.dart';
import 'change_password_screen.dart';
import 'session_controller.dart';
import 'session_watcher.dart';

/// Chỉ dựng [signedIn] khi đã đăng nhập.
///
/// Mặc định màn mở đầu phủ lên trên cho tới khi hoạt ảnh xong. Truyền [signedOut] để dùng màn
/// đăng nhập riêng, không có hoạt ảnh.
class SessionGate extends StatefulWidget {
  const SessionGate({
    super.key,
    required this.controller,
    required this.title,
    required this.signedIn,
    this.signedOut,
    this.copyright = appCopyright,
  });

  final SessionController controller;
  final String title;
  final WidgetBuilder signedIn;
  final WidgetBuilder? signedOut;
  final String copyright;

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  bool _introVisible = true;
  bool _hasEntered = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (widget.controller.status != SessionStatus.signedOut || !mounted) return;
    // Màn hình mở chồng nằm trên cổng này, nên phải đóng để lộ màn mở đầu.
    Navigator.of(context).popUntil((route) => route.isFirst);
    if (!_introVisible) setState(() => _introVisible = true);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final signedOut = widget.signedOut;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return Stack(
          fit: StackFit.expand,
          children: [
            if (controller.status == SessionStatus.signedIn)
              SessionWatcher(onRefresh: controller.refresh, child: widget.signedIn(context)),
            if (controller.status == SessionStatus.mustChangePassword)
              SessionWatcher(
                onRefresh: controller.refresh,
                child: ChangePasswordScreen(controller: controller, forced: true),
              ),
            if (signedOut != null && controller.status == SessionStatus.signedOut)
              signedOut(context),
            if (signedOut != null && controller.status == SessionStatus.unknown)
              const ColoredBox(color: AppPalette.surface),
            if (signedOut == null && _introVisible)
              IntroOverlay(
                controller: controller,
                title: widget.title,
                copyright: widget.copyright,
                skipEntrance: _hasEntered,
                onFinished: () => setState(() {
                  _introVisible = false;
                  _hasEntered = true;
                }),
              ),
          ],
        );
      },
    );
  }
}
