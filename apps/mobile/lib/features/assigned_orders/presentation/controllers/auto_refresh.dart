import 'dart:async';

/// Tự tải lại màn Giao Hàng (research R5): có mạng thì mỗi 2 phút; lần tải trước lỗi mạng thì mỗi 10 giây
/// để biết có mạng lại mà không cần thư viện; app ở nền thì dừng; đang kéo thẻ thì hoãn tới khi thả.
class AutoRefresh {
  AutoRefresh({
    required this.load,
    this.busy,
    this.online = const Duration(minutes: 2),
    this.offline = const Duration(seconds: 10),
  });

  /// Tải lại; trả false khi không tới được máy chủ (đang xem bản lưu).
  final Future<bool> Function() load;

  /// True khi không nên tải lúc này (đang kéo thẻ).
  final bool Function()? busy;
  final Duration online, offline;

  Timer? _timer;
  bool _paused = false;
  bool _lastOk = true;

  void start() {
    _paused = false;
    _schedule();
  }

  /// Một lần tải từ ngoài (kéo để làm mới, mở app) vừa xong: hẹn lần sau theo kết quả đó.
  void loaded({required bool ok}) {
    _lastOk = ok;
    if (!_paused) _schedule();
  }

  /// App xuống nền.
  void pause() {
    _paused = true;
    _timer?.cancel();
  }

  /// App trở lại: tải ngay rồi hẹn tiếp.
  void resume() {
    _paused = false;
    _timer?.cancel();
    unawaited(_run());
  }

  void _schedule([Duration? after]) {
    _timer?.cancel();
    _timer = Timer(after ?? (_lastOk ? online : offline), () => unawaited(_run()));
  }

  Future<void> _run() async {
    if (_paused) return;
    if (busy?.call() ?? false) return _schedule(const Duration(seconds: 1));
    _lastOk = await load();
    if (!_paused) _schedule();
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
