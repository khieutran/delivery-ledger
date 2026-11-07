import 'package:flutter/material.dart';

import 'change_password_screen.dart';
import 'session_controller.dart';
import 'session_store.dart';

const _roleLabels = {'ADMIN': 'Quản lý', 'COURIER': 'Nhân viên giao'};

class ProfileView extends StatelessWidget {
  const ProfileView({
    super.key,
    required this.user,
    required this.onChangePassword,
    required this.onLogout,
  });

  final AuthUser user;
  final VoidCallback onChangePassword;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(title: const Text('Họ tên'), subtitle: Text(user.fullName)),
        ListTile(title: const Text('Số điện thoại'), subtitle: Text(user.phone)),
        ListTile(
          title: const Text('Vai trò'),
          subtitle: Text(_roleLabels[user.role] ?? user.role),
        ),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: onChangePassword, child: const Text('Đổi mật khẩu')),
        const SizedBox(height: 8),
        TextButton(onPressed: onLogout, child: const Text('Đăng xuất')),
      ],
    );
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller});

  final SessionController controller;

  @override
  Widget build(BuildContext context) {
    final user = controller.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Hồ sơ')),
      body: user == null
          ? const SizedBox.shrink()
          : ProfileView(
              user: user,
              onChangePassword: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChangePasswordScreen(controller: controller, forced: false),
                ),
              ),
              onLogout: controller.logout,
            ),
    );
  }
}
