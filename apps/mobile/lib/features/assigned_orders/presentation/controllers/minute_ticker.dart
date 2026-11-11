import 'dart:async';

/// Báo ở mỗi đầu phút để màn tính lại số phút gần trễ, trễ (research R3).
class MinuteTicker {
  MinuteTicker({required this.onTick, DateTime Function()? now}) : _now = now ?? DateTime.now;

  final void Function() onTick;
  final DateTime Function() _now;
  Timer? _first;
  Timer? _every;

  void start() {
    dispose();
    final now = _now();
    final intoMinute = Duration(seconds: now.second, milliseconds: now.millisecond, microseconds: now.microsecond);
    _first = Timer(const Duration(minutes: 1) - intoMinute, () {
      onTick();
      _every = Timer.periodic(const Duration(minutes: 1), (_) => onTick());
    });
  }

  void dispose() {
    _first?.cancel();
    _every?.cancel();
    _first = null;
    _every = null;
  }
}
