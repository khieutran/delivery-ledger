import 'package:flutter/material.dart';

/// Khoảng cách dưới mỗi thẻ trong danh sách; bóng không phủ phần này.
const _gap = 12.0;

/// Thẻ đang được kéo (specs/010 R5): to dần tới 1,03 và đổ bóng, như được nhấc khỏi danh sách.
/// Giảm chuyển động thì không phóng to, bóng hiện ngay. Dùng cho `proxyDecorator` của `ReorderableListView`.
Widget liftedCardDecorator(Widget child, int index, Animation<double> animation) {
  return AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) {
      final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      final lift = still ? 1.0 : Curves.easeOut.transform(animation.value);
      return Transform.scale(
        scale: still ? 1 : 1 + 0.03 * lift,
        child: Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              Positioned.fill(
                bottom: _gap,
                child: DecoratedBox(
                  key: const Key('lifted-shadow'),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.28 * lift),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                ),
              ),
              child!,
            ],
          ),
        ),
      );
    },
  );
}
