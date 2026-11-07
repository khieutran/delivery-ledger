import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

const _wideBreakpoint = 840.0;
const _wideSurface = Color(0xFFF4F8FD);
const _narrowHeaderHeight = 96.0;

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
              : _buildNarrow(context);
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
          child: IntroScene(key: const Key('login-brand'), title: title, showButton: false),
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

  Widget _buildNarrow(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          key: const Key('login-brand'),
          decoration: const BoxDecoration(gradient: AppPalette.skyGradient),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: _narrowHeaderHeight,
              child: Center(
                child: Text(
                  title.toUpperCase(),
                  style: brandSerif(fontSize: 36, color: Colors.white),
                ),
              ),
            ),
          ),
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
