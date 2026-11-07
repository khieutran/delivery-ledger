import 'package:flutter/material.dart';

import '../network/api_client.dart';
import 'session_controller.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key, required this.controller, required this.forced});

  final SessionController controller;

  /// Đang dùng mật khẩu tạm: không có nút quay lại, chỉ đổi hoặc đăng xuất.
  final bool forced;

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_current.text.isEmpty || _next.text.isEmpty || _confirm.text.isEmpty) {
      setState(() => _error = 'Vui lòng nhập đủ các ô');
      return;
    }
    if (_next.text != _confirm.text) {
      setState(() => _error = 'Mật khẩu xác nhận không khớp');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    String? error;
    try {
      await widget.controller.changePassword(_current.text, _next.text);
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
    if (error == null && !widget.forced) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đổi mật khẩu'),
        automaticallyImplyLeading: !widget.forced,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.forced) ...[
                    const Text('Bạn cần đổi mật khẩu tạm trước khi tiếp tục'),
                    const SizedBox(height: 16),
                  ],
                  TextField(
                    key: const Key('password-current'),
                    controller: _current,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Mật khẩu hiện tại'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('password-new'),
                    controller: _next,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Mật khẩu mới'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('password-confirm'),
                    controller: _confirm,
                    obscureText: true,
                    onSubmitted: (_) => _submitting ? null : _submit(),
                    decoration: const InputDecoration(labelText: 'Nhập lại mật khẩu mới'),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  ElevatedButton(
                    key: const Key('password-submit'),
                    onPressed: _submitting ? null : _submit,
                    child: const Text('Lưu mật khẩu'),
                  ),
                  if (widget.forced)
                    TextButton(
                      onPressed: widget.controller.logout,
                      child: const Text('Đăng xuất'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
