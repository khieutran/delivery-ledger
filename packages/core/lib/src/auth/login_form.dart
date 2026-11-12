import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../network/api_client.dart';
import '../theme/app_palette.dart';
import 'session_controller.dart';

const sessionExpiredNotice = 'Phiên đăng nhập đã hết hạn, vui lòng đăng nhập lại';

class LoginForm extends StatefulWidget {
  const LoginForm({super.key, required this.controller, this.notice, this.onBusyChanged});

  final SessionController controller;

  /// Báo đang gửi đăng nhập (true) và khi lỗi (false), để màn mở đầu đóng form và hiện vòng tải.
  final ValueChanged<bool>? onBusyChanged;

  /// Lời giải thích hiện trên form, ví dụ phiên đã hết hạn.
  final String? notice;

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  bool _passwordHidden = true;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_phone.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'Vui lòng nhập số điện thoại và mật khẩu');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    if (widget.onBusyChanged != null) {
      FocusScope.of(context).unfocus();
      widget.onBusyChanged!(true);
    }

    String? error;
    try {
      await widget.controller.login(_phone.text, _password.text);
      TextInput.finishAutofillContext();
    } on ApiException catch (exception) {
      error = exception.message;
    } on ConnectionException {
      error = 'Không kết nối được máy chủ, vui lòng thử lại';
    }

    if (!mounted) return;
    if (error != null) _password.clear();
    setState(() {
      _submitting = false;
      _error = error;
    });
    if (error != null) widget.onBusyChanged?.call(false);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final message = error ?? widget.notice;
    return AutofillGroup(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Chào mừng trở lại', style: brandSerif(fontSize: 34, color: AppPalette.ink)),
          const SizedBox(height: 4),
          const Text(
            'Nhập tài khoản để tiếp tục',
            style: TextStyle(color: AppPalette.muted, fontSize: 16, height: 1.4),
          ),
          const SizedBox(height: 24),
          const _FieldLabel('Số điện thoại'),
          TextField(
            key: const Key('login-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.telephoneNumber],
            style: const TextStyle(color: AppPalette.ink, fontSize: 17),
            decoration: _fieldDecoration(icon: Icons.phone_outlined),
          ),
          const SizedBox(height: 18),
          const _FieldLabel('Mật khẩu'),
          TextField(
            key: const Key('login-password'),
            controller: _password,
            obscureText: _passwordHidden,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            onSubmitted: (_) => _submitting ? null : _submit(),
            style: const TextStyle(color: AppPalette.ink, fontSize: 17),
            decoration: _fieldDecoration(
              icon: Icons.lock_outline,
              suffix: IconButton(
                tooltip: _passwordHidden ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                icon: Icon(
                  _passwordHidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: AppPalette.muted,
                ),
                onPressed: () => setState(() => _passwordHidden = !_passwordHidden),
              ),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 16),
            _MessageBanner(text: message, isError: error != null),
          ],
          const SizedBox(height: 22),
          ElevatedButton(
            key: const Key('login-submit'),
            onPressed: _submitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppPalette.primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppPalette.primaryPressed,
              disabledForegroundColor: Colors.white,
              minimumSize: const Size(0, 56),
              fixedSize: const Size.fromHeight(56),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            child: _submitting
                ? const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                      ),
                      SizedBox(width: 12),
                      Flexible(child: Text('Đang đăng nhập...')),
                    ],
                  )
                : const Text('Đăng nhập'),
          ),
        ],
      ),
    );
  }
}

InputDecoration _fieldDecoration({required IconData icon, Widget? suffix}) {
  OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    filled: true,
    fillColor: AppPalette.surface,
    prefixIcon: Icon(icon, color: AppPalette.muted),
    suffixIcon: suffix,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 19),
    border: outline(AppPalette.border, 1),
    enabledBorder: outline(AppPalette.border, 1),
    focusedBorder: outline(AppPalette.primary, 2),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(color: AppPalette.ink, fontSize: 15, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.text, required this.isError});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final foreground = isError ? AppPalette.errorText : AppPalette.noticeText;
    final background = isError ? AppPalette.errorSurface : AppPalette.noticeSurface;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Icon(
                isError ? Icons.error_outline : Icons.info_outline,
                color: foreground,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(text, style: TextStyle(color: foreground, fontSize: 15, height: 1.35)),
            ),
          ],
        ),
      ),
    );
  }
}
