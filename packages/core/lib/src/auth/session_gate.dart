import 'dart:async';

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
    this.prepare,
  });

  final SessionController controller;
  final String title;
  final WidgetBuilder signedIn;
  final WidgetBuilder? signedOut;
  final String copyright;

  /// Việc tải trước khi dựng [signedIn] (ví dụ đơn hôm nay), gọi một lần mỗi lần vào phiên.
  /// Lỗi bị bỏ qua và chờ tối đa [prepareTimeout]; màn chính tự báo lỗi tải như thường.
  final Future<void> Function()? prepare;

  static const prepareTimeout = Duration(seconds: 8);

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  bool _introVisible = true;
  bool _hasEntered = false;

  /// Đã gọi [SessionGate.prepare] cho phiên hiện tại, và đã xong chưa.
  bool _prepareStarted = false;
  bool _prepared = false;

  /// Tăng mỗi lần ra khỏi phiên, để lần tải của phiên cũ không mở cửa cho phiên mới.
  int _session = 0;

  bool get _ready =>
      widget.prepare == null || _prepared || widget.controller.status == SessionStatus.mustChangePassword;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onSessionChanged);
    _startPrepare();
  }

  void _startPrepare() {
    final prepare = widget.prepare;
    if (prepare == null || _prepareStarted || widget.controller.status != SessionStatus.signedIn) return;
    _prepareStarted = true;
    final session = _session;
    unawaited(() async {
      try {
        await prepare().timeout(SessionGate.prepareTimeout);
      } catch (_) {
        // Màn chính tự báo lỗi tải; ở đây chỉ cần không chặn người dùng.
      }
      if (mounted && session == _session) setState(() => _prepared = true);
    }());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (!mounted) return;
    _startPrepare();
    if (widget.controller.status != SessionStatus.signedOut) return;
    _session++;
    _prepareStarted = false;
    _prepared = false;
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
            if (controller.status == SessionStatus.signedIn && _ready)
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
                ready: _ready,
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
