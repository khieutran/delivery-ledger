import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../network/api_client.dart';
import 'login_brand_panel.dart';
import 'session_controller.dart';

const _primary = Color(0xFF1565C0);
const _ink = Color(0xFF10253F);
const _muted = Color(0xFF4F6275);
const _border = Color(0xFF7B8FA1);
const _surface = Colors.white;
const _wideSurface = Color(0xFFF4F8FD);
const _wideBreakpoint = 840.0;

/// Màn thấp hơn mức này thì thu gọn khối thương hiệu để nút Đăng nhập luôn thấy được.
const _fullBrandMinHeight = 680.0;

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller, required this.title, this.notice});

  final SessionController controller;
  final String title;

  /// Lời giải thích hiện trên form, ví dụ phiên đã hết hạn.
  final String? notice;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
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
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  Widget _buildForm() {
    return AutofillGroup(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Chào mừng trở lại',
            style: TextStyle(color: _ink, fontSize: 26, height: 1.2, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Nhập tài khoản để tiếp tục',
            style: TextStyle(color: _muted, fontSize: 16, height: 1.4),
          ),
          const SizedBox(height: 28),
          const _FieldLabel('Số điện thoại'),
          TextField(
            key: const Key('login-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.telephoneNumber],
            style: const TextStyle(color: _ink, fontSize: 17),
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
            style: const TextStyle(color: _ink, fontSize: 17),
            decoration: _fieldDecoration(
              icon: Icons.lock_outline,
              suffix: IconButton(
                tooltip: _passwordHidden ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                icon: Icon(
                  _passwordHidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: _muted,
                ),
                onPressed: () => setState(() => _passwordHidden = !_passwordHidden),
              ),
            ),
          ),
          _buildMessage(),
          const SizedBox(height: 24),
          ElevatedButton(
            key: const Key('login-submit'),
            onPressed: _submitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFF3F7CC7),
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

  Widget _buildMessage() {
    final error = _error;
    final notice = widget.notice;
    final text = error ?? notice;
    return AnimatedSize(
      duration: _motion(context, const Duration(milliseconds: 180)),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: text == null
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 18),
              child: _MessageBanner(text: text, isError: error != null),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _primary,
        body: LayoutBuilder(
          builder: (context, constraints) {
            return constraints.maxWidth >= _wideBreakpoint
                ? _buildWide()
                : _buildNarrow(constraints.maxHeight);
          },
        ),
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
            title: widget.title,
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
                      color: _surface,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [
                        BoxShadow(color: Color(0x14102A43), blurRadius: 32, offset: Offset(0, 12)),
                      ],
                    ),
                    child: _buildForm(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNarrow(double height) {
    final compact = MediaQuery.viewInsetsOf(context).bottom > 0 || height < _fullBrandMinHeight;
    final topInset = MediaQuery.paddingOf(context).top;
    final brandHeight = compact ? topInset + 84 : (height * 0.36).clamp(200.0, 320.0) + topInset;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedContainer(
          duration: _motion(context, const Duration(milliseconds: 220)),
          curve: Curves.easeOutCubic,
          height: brandHeight,
          child: LoginBrandPanel(
            key: const Key('login-brand'),
            title: widget.title,
            compact: compact,
          ),
        ),
        Expanded(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: _buildForm(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Duration _motion(BuildContext context, Duration duration) {
  return MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

InputDecoration _fieldDecoration({required IconData icon, Widget? suffix}) {
  OutlineInputBorder outline(Color color, double width) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: color, width: width),
      );

  return InputDecoration(
    filled: true,
    fillColor: _surface,
    prefixIcon: Icon(icon, color: _muted),
    suffixIcon: suffix,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 19),
    border: outline(_border, 1),
    enabledBorder: outline(_border, 1),
    focusedBorder: outline(_primary, 2),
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
        style: const TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w600),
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
    final foreground = isError ? const Color(0xFFB3261E) : const Color(0xFF7A4300);
    final background = isError ? const Color(0xFFFDECEA) : const Color(0xFFFFF3E0);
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
