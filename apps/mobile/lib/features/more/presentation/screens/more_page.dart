import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../../../shared/widgets/gradient_header.dart';
import '../../../announcements/presentation/controllers/announcements_controller.dart';
import '../../../announcements/presentation/screens/announcements_screen.dart';
import '../../../catalog/presentation/controllers/catalog_controller.dart';
import '../../../catalog/presentation/screens/catalog_screen.dart';
import '../../../catalog/presentation/screens/company_screen.dart';
import '../../../schedule/presentation/controllers/schedule_controller.dart';
import '../../../schedule/presentation/screens/schedule_screen.dart';

/// Tra cứu (thông báo, gói và mẫu, công ty), hồ sơ, đổi mật khẩu, kiểm tra kết nối và đăng xuất.
class MorePage extends StatelessWidget {
  const MorePage({
    super.key,
    required this.controller,
    required this.onCheckConnection,
    this.onLogout,
    this.announcements,
    this.catalog,
    this.schedule,
  });

  final SessionController controller;

  /// Thông báo công ty (specs/013 US3); không có thì không có mục.
  final AnnouncementsController? announcements;

  /// Gói và mẫu, Công ty (specs/013 US4, US5); không có thì không có hai mục này.
  final CatalogController? catalog;

  /// Lịch làm việc (specs/014); không có thì không có mục.
  final ScheduleController? schedule;
  final VoidCallback onCheckConnection;
  final VoidCallback? onLogout;

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    final user = controller.user;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GradientHeader(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user?.fullName ?? '', style: brandSerif(fontSize: 34, color: Colors.white, height: 1.15)),
                  const SizedBox(height: 4),
                  Text(user?.phone ?? '', style: const TextStyle(color: Colors.white, fontSize: 16)),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (schedule != null || announcements != null || catalog != null) ...[
                  Material(
                    color: AppPalette.surface,
                    borderRadius: BorderRadius.circular(18),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        if (schedule != null) ...[
                          _Item(
                            key: const Key('more-schedule'),
                            icon: Icons.calendar_month_outlined,
                            label: 'Lịch làm việc',
                            onTap: () => _open(context, ScheduleScreen(controller: schedule!)),
                          ),
                          if (announcements != null || catalog != null) const Divider(height: 1),
                        ],
                        if (announcements != null)
                          ListenableBuilder(
                            listenable: announcements!,
                            builder: (context, _) => _Item(
                              key: const Key('more-announcements'),
                              icon: Icons.notifications_none,
                              label: 'Thông báo',
                              count: announcements!.unreadCount,
                              countKey: const Key('more-unread'),
                              onTap: () => _open(context, AnnouncementsScreen(controller: announcements!)),
                            ),
                          ),
                        if (catalog != null) ...[
                          if (announcements != null) const Divider(height: 1),
                          _Item(
                            key: const Key('more-catalog'),
                            icon: Icons.inventory_2_outlined,
                            label: 'Gói và mẫu',
                            onTap: () => _open(context, CatalogScreen(controller: catalog!)),
                          ),
                          const Divider(height: 1),
                          _Item(
                            key: const Key('more-company'),
                            icon: Icons.business_outlined,
                            label: 'Công ty',
                            onTap: () => _open(context, CompanyScreen(controller: catalog!)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Material(
                  color: AppPalette.surface,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      _Item(
                        key: const Key('more-profile'),
                        icon: Icons.person_outline,
                        label: 'Hồ sơ',
                        onTap: () => _open(context, ProfileScreen(controller: controller)),
                      ),
                      const Divider(height: 1),
                      _Item(
                        key: const Key('more-password'),
                        icon: Icons.lock_outline,
                        label: 'Đổi mật khẩu',
                        onTap: () => _open(context, ChangePasswordScreen(controller: controller, forced: false)),
                      ),
                      const Divider(height: 1),
                      _Item(
                        key: const Key('more-connection'),
                        icon: Icons.cloud_outlined,
                        label: 'Kiểm tra kết nối',
                        onTap: onCheckConnection,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  color: AppPalette.surface,
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: _Item(
                    key: const Key('more-logout'),
                    icon: Icons.logout,
                    label: 'Đăng xuất',
                    color: CourierColors.end,
                    showArrow: false,
                    onTap: onLogout ?? controller.logout,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppPalette.ink,
    this.showArrow = true,
    this.count = 0,
    this.countKey,
  });

  /// Số đỏ cạnh mục (ví dụ thông báo chưa đọc); 0 thì ẩn.
  final int count;
  final Key? countKey;

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final bool showArrow;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 56,
      leading: Icon(icon, color: color),
      title: Text(
        label,
        style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w600),
      ),
      trailing: !showArrow
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (count > 0) UnreadBadge(key: countKey, count: count),
                const Icon(Icons.chevron_right, color: AppPalette.muted),
              ],
            ),
      onTap: onTap,
    );
  }
}

/// Số chưa đọc màu đỏ, chữ trắng (bản mẫu specs/013).
class UnreadBadge extends StatelessWidget {
  const UnreadBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$count chưa đọc',
    excludeSemantics: true,
    child: Container(
      constraints: const BoxConstraints(minWidth: 22),
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: CourierColors.end, borderRadius: BorderRadius.circular(11)),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    ),
  );
}
