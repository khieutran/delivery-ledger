import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../widgets/login_brand_panel.dart';

const _wideBreakpoint = 840.0;
const _wideSurface = Color(0xFFF4F8FD);

/// Màn thấp hơn mức này thì thu gọn khối thương hiệu để nút Đăng nhập luôn thấy được.
const _fullBrandMinHeight = 680.0;

class LoginPage extends StatelessWidget {
  const LoginPage({super.key, required this.controller, required this.title});

  final SessionController controller;
  final String title;

  Widget _form() {
    final expired = controller.signedOutReason == SignedOutReason.sessionExpired;
    return LoginForm(controller: controller, notice: expired ? sessionExpiredNotice : null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.surface,
      body: LayoutBuilder(
        builder: (context, constraints) {
          return constraints.maxWidth >= _wideBreakpoint
              ? _buildWide()
              : _buildNarrow(context, constraints.maxHeight);
        },
      ),
    );
  }

  Widget _buildWide() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 5,
          child: LoginBrandPanel(
            key: const Key('login-brand'),
            title: title,
            compact: false,
            large: true,
          ),
        ),
        Expanded(
          flex: 6,
          child: ColoredBox(
            color: _wideSurface,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppPalette.surface,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(color: Color(0x14102A43), blurRadius: 32, offset: Offset(0, 12)),
                      ],
                    ),
                    child: _form(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNarrow(BuildContext context, double height) {
    final compact = MediaQuery.viewInsetsOf(context).bottom > 0 || height < _fullBrandMinHeight;
    final topInset = MediaQuery.paddingOf(context).top;
    final brandHeight = compact ? topInset + 84 : (height * 0.36).clamp(200.0, 320.0) + topInset;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: brandHeight,
          child: LoginBrandPanel(key: const Key('login-brand'), title: title, compact: compact),
        ),
        Expanded(
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: _form(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
