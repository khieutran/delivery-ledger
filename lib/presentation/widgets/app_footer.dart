import 'package:flutter/material.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/strings.dart';

/// AppFooter - Bottom navigation matching reference design
/// 
/// Icons:
/// - Giao Hàng: Motorbike icon
/// - Thu Nhập: Dollar sign in circle
/// - Thêm: Three dots
class AppFooter extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const AppFooter({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFE8E8E8), // Light grey background
        border: Border(
          top: BorderSide(
            color: AppColors.lightGrey,
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Giao Hàng - Motorbike icon
              _NavItem(
                icon: _MotorbikeIcon(
                  color: currentIndex == 0 ? AppColors.blue : AppColors.grey,
                ),
                label: 'Giao Hàng',
                isSelected: currentIndex == 0,
                onTap: () => onTap(0),
              ),
              
              // Thu Nhập - Dollar icon
              _NavItem(
                icon: Icon(
                  Icons.monetization_on_outlined,
                  size: 24,
                  color: currentIndex == 1 ? AppColors.blue : AppColors.grey,
                ),
                label: 'Thu Nhập',
                isSelected: currentIndex == 1,
                onTap: () => onTap(1),
              ),
              
              // Thêm - Three dots
              _NavItem(
                icon: Icon(
                  Icons.more_horiz,
                  size: 28,
                  color: currentIndex == 2 ? AppColors.blue : AppColors.grey,
                ),
                label: 'Thêm',
                isSelected: currentIndex == 2,
                onTap: () => onTap(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Navigation item
class _NavItem extends StatelessWidget {
  final Widget icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? AppColors.blue : AppColors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom motorbike icon matching reference design
class _MotorbikeIcon extends StatelessWidget {
  final Color color;

  const _MotorbikeIcon({required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(24, 24),
      painter: _MotorbikeIconPainter(color: color),
    );
  }
}

class _MotorbikeIconPainter extends CustomPainter {
  final Color color;

  _MotorbikeIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);

    // Wheels
    canvas.drawCircle(Offset(center.dx - 7, center.dy + 5), 4.5, paint);
    canvas.drawCircle(Offset(center.dx + 7, center.dy + 5), 4.5, paint);

    // Frame
    final framePath = Path()
      ..moveTo(center.dx - 5, center.dy - 3)
      ..lineTo(center.dx - 2, center.dy - 3)
      ..lineTo(center.dx + 1, center.dy - 1)
      ..lineTo(center.dx + 5, center.dy + 1)
      ..moveTo(center.dx - 4, center.dy - 1)
      ..lineTo(center.dx + 2, center.dy + 2)
      ..moveTo(center.dx - 1, center.dy - 5)
      ..lineTo(center.dx + 3, center.dy - 5);

    canvas.drawPath(framePath, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
