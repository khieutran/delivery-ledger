import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'bike_painter.dart';

const appCopyright = '© 2026 - kiotrandev';

/// Nền xanh, tên ba dòng, xe và dòng bản quyền của màn mở đầu.
class IntroScene extends StatelessWidget {
  const IntroScene({
    super.key,
    required this.title,
    this.copyright = appCopyright,
    this.bikeShift = 0,
    this.wheelTurns = 0,
    this.speed = 0,
    this.showBike = true,
    this.showButton = true,
    this.buttonOpacity = 0,
    this.onStart,
    this.loading = false,
  });

  final String title;
  final String copyright;

  /// Độ lệch của xe so với giữa, tính bằng phần của chiều rộng màn hình.
  final double bikeShift;
  final double wheelTurns;
  final double speed;
  final bool showBike;

  /// Tắt thì bỏ luôn chỗ của nút, dùng khi màn này chỉ để trưng.
  final bool showButton;
  final double buttonOpacity;

  /// Null thì nút không bấm được.
  final VoidCallback? onStart;

  /// Đang đăng nhập hoặc tải sẵn: chỗ nút Đăng nhập thành vòng tải "Đang vào…".
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final words = title.toUpperCase().split(' ');
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppPalette.skyGradient),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            final width = constraints.maxWidth;
            final bikeHeight = (height * 0.17).clamp(64.0, 170.0);
            final fontSize = (height * 0.125).clamp(44.0, 112.0);
            return Column(
              children: [
                const Spacer(flex: 2),
                Flexible(
                  flex: 12,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Semantics(
                      header: true,
                      label: title,
                      excludeSemantics: true,
                      child: MediaQuery.withNoTextScaling(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final word in words)
                              Text(
                                word,
                                style: brandSerif(
                                  fontSize: fontSize,
                                  color: Colors.white,
                                  height: 1.16,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: height * 0.035),
                SizedBox(
                  height: bikeHeight,
                  width: double.infinity,
                  child: showBike
                      ? Transform.translate(
                          offset: Offset(bikeShift * width, 0),
                          child: Center(
                            child: ExcludeSemantics(
                              child: CustomPaint(
                                key: const Key('intro-bike'),
                                size: Size(bikeHeight * BikePainter.aspectRatio, bikeHeight),
                                painter: BikePainter(wheelTurns: wheelTurns, speed: speed),
                              ),
                            ),
                          ),
                        )
                      : null,
                ),
                if (showButton) ...[
                  SizedBox(height: height * 0.04),
                  SizedBox(
                    height: 56,
                    child: loading
                        ? const _Loading()
                        : IgnorePointer(
                            ignoring: onStart == null,
                            child: Opacity(
                              opacity: buttonOpacity,
                              child: Transform.translate(
                                offset: Offset(0, 12 * (1 - buttonOpacity)),
                                child: ElevatedButton(
                                  key: const Key('intro-start'),
                                  onPressed: onStart ?? () {},
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: AppPalette.skyBottom,
                                    elevation: 0,
                                    fixedSize: const Size(232, 56),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                                    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                                  ),
                                  child: const Text('Đăng nhập'),
                                ),
                              ),
                            ),
                          ),
                  ),
                ],
                const Spacer(flex: 3),
                Padding(
                  padding: const EdgeInsets.only(bottom: 20),
                  child: Text(
                    copyright,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Vòng tải trắng kèm chữ, đứng đúng chỗ nút Đăng nhập.
class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Row(
      key: Key('intro-loading'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(dimension: 26, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)),
        SizedBox(width: 14),
        Text(
          'Đang vào…',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
