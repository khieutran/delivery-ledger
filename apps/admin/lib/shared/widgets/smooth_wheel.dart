import 'package:flutter/widgets.dart';

/// Cuộn danh sách bằng bánh xe chuột cho êm trên web.
///
/// Flutter Web mặc định cho mỗi nấc bánh xe nhảy thẳng khoảng 100 px trong một khung hình, nhìn như giật dù vẫn đủ
/// 60 khung/giây. Bộ điều khiển này cho nấc lớn trượt tới đích trong [duration], cộng dồn khi lăn liên tiếp. Nhịp nhỏ
/// của touchpad (vốn đã liền mạch) vẫn đi ngay như cũ.
class SmoothWheelController extends ScrollController {
  SmoothWheelController({super.initialScrollOffset, super.keepScrollOffset, super.debugLabel});

  /// Nhịp cuộn từ chừng này trở lên coi là một nấc bánh xe chuột.
  static const wheelStep = 40.0;
  static const duration = Duration(milliseconds: 180);

  @override
  ScrollPosition createScrollPosition(ScrollPhysics physics, ScrollContext context, ScrollPosition? oldPosition) =>
      _SmoothWheelPosition(
        physics: physics,
        context: context,
        initialPixels: initialScrollOffset,
        keepScrollOffset: keepScrollOffset,
        oldPosition: oldPosition,
        debugLabel: debugLabel,
      );
}

class _SmoothWheelPosition extends ScrollPositionWithSingleContext {
  _SmoothWheelPosition({
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
  });

  /// Đích đang trượt tới; nấc tiếp theo cộng từ đây để lăn nhanh không bị mất nấc.
  double? _target;

  @override
  void pointerScroll(double delta) {
    if (delta.abs() < SmoothWheelController.wheelStep) {
      _target = null;
      super.pointerScroll(delta);
      return;
    }
    final target = ((_target ?? pixels) + delta).clamp(minScrollExtent, maxScrollExtent).toDouble();
    if (target == (_target ?? pixels)) return;
    _target = target;
    animateTo(target, duration: SmoothWheelController.duration, curve: Curves.easeOutCubic).whenComplete(() {
      if (_target == target) _target = null;
    });
  }
}
