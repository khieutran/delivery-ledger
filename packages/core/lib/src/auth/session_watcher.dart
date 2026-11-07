import 'dart:async';

import 'package:flutter/widgets.dart';

/// Kiểm tra lại phiên định kỳ và khi quay lại app, để tài khoản bị khóa không ở lại trong app.
class SessionWatcher extends StatefulWidget {
  const SessionWatcher({super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<SessionWatcher> createState() => _SessionWatcherState();
}

class _SessionWatcherState extends State<SessionWatcher> with WidgetsBindingObserver {
  static const _interval = Duration(seconds: 60);

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _timer = Timer.periodic(_interval, (_) => widget.onRefresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.onRefresh();
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
