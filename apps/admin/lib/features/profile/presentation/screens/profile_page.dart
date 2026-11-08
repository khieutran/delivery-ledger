import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../../../shared/widgets/men_lam.dart';

const _roleLabels = {'ADMIN': 'Quản lý', 'COURIER': 'Nhân viên giao'};

/// Hồ sơ người quản lý, mở ngay trong khung chính của trang quản lý.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.user, required this.onChangePassword, required this.onLogout});

  final AuthUser user;
  final VoidCallback onChangePassword;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        const PageHeader(title: 'Hồ sơ', subtitle: 'Thông tin tài khoản đang đăng nhập'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              key: const Key('profile-card'),
              constraints: const BoxConstraints(maxWidth: 560),
              child: DoubleRuleFrame(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Field(label: 'Họ tên', value: user.fullName),
                    _Field(label: 'Số điện thoại', value: user.phone),
                    _Field(label: 'Vai trò', value: _roleLabels[user.role] ?? user.role, last: true),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: onChangePassword,
                          icon: const Icon(Icons.key_outlined),
                          label: const Text('Đổi mật khẩu'),
                        ),
                        TextButton.icon(
                          onPressed: onLogout,
                          style: TextButton.styleFrom(foregroundColor: AdminColors.son),
                          icon: const Icon(Icons.logout),
                          label: const Text('Đăng xuất'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.value, this.last = false});

  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: AdminColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11.5,
              letterSpacing: 1.4,
              color: AdminColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AdminColors.ink),
          ),
        ],
      ),
    );
  }
}
