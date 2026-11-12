import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../data/settings_repository.dart';

final _accountName = RegExp(r'^[A-Z0-9 .,&-]{1,50}$');

/// Chữ in hoa khi gõ tên chủ tài khoản.
class _UpperCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}

/// Tài khoản nhận chuyển khoản của công ty (specs/011 US5): ngân hàng hỗ trợ VietQR, số tài khoản, tên chủ tài khoản,
/// kèm mã VietQR mẫu 10.000đ để quét thử trước khi nhân viên dùng.
class BankAccountPanel extends StatefulWidget {
  const BankAccountPanel({super.key, required this.settings, required this.onSave});

  final CompanySettings settings;
  final Future<void> Function(({String bin, String account, String name}) bank) onSave;

  @override
  State<BankAccountPanel> createState() => _BankAccountPanelState();
}

class _BankAccountPanelState extends State<BankAccountPanel> {
  final _form = GlobalKey<FormState>();
  late String? _bin = widget.settings.bankBin.isEmpty ? null : widget.settings.bankBin;
  late final _account = TextEditingController(text: widget.settings.bankAccount);
  late final _name = TextEditingController(text: widget.settings.bankAccountName);
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _account.addListener(_refresh);
    _name.addListener(_refresh);
  }

  @override
  void dispose() {
    _account.dispose();
    _name.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  bool get _complete =>
      _bin != null && _account.text.trim().contains(_accountPattern) && _accountName.hasMatch(_name.text.trim());

  static final _accountPattern = RegExp(r'^\d{6,19}$');

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.onSave((bin: _bin!, account: _account.text.trim(), name: _name.text.trim()));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: const Key('settings-bank'),
          initialValue: _bin,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Ngân hàng'),
          items: [for (final bank in vietQrBanks) DropdownMenuItem(value: bank.bin, child: Text(bank.name))],
          onChanged: (value) => setState(() => _bin = value),
          validator: (value) => value == null ? 'Chọn ngân hàng' : null,
        ),
        const SizedBox(height: 14),
        TextFormField(
          key: const Key('settings-bank-account'),
          controller: _account,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(labelText: 'Số tài khoản'),
          validator: (value) =>
              _account.text.trim().contains(_accountPattern) ? null : 'Số tài khoản gồm 6 tới 19 chữ số',
        ),
        const SizedBox(height: 14),
        TextFormField(
          key: const Key('settings-bank-name'),
          controller: _name,
          inputFormatters: [_UpperCase()],
          decoration: const InputDecoration(
            labelText: 'Tên chủ tài khoản',
            helperText: 'Chữ in hoa không dấu, ví dụ CONG TY MAU',
          ),
          validator: (value) =>
              _accountName.hasMatch((value ?? '').trim()) ? null : 'Viết in hoa không dấu, tối đa 50 ký tự',
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('settings-bank-save'),
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Đang lưu…' : 'Lưu tài khoản'),
          ),
        ),
      ],
    );
    // Xem trước mã mẫu đặt cạnh ô nhập: quét thử bằng app ngân hàng trước khi lưu.
    final preview = SizedBox(
      width: 172,
      child: _complete
          ? Column(
              children: [
                VietQrView(
                  bin: _bin!,
                  account: _account.text.trim(),
                  accountName: _name.text.trim(),
                  amountVnd: 10000,
                  content: 'THU NGHIEM',
                  size: 140,
                  showDetails: false,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Mã mẫu 10.000đ, quét thử bằng app ngân hàng',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AdminColors.muted),
                ),
              ],
            )
          : const Text(
              'Nhập đủ ba ô để xem trước mã VietQR. Chưa cài thì nhân viên không chọn được Chuyển khoản.',
              style: TextStyle(fontSize: 13, color: AdminColors.muted),
            ),
    );
    return Form(
      key: _form,
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= 480
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: fields),
                  const SizedBox(width: 20),
                  preview,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [fields, const SizedBox(height: 16), preview],
              ),
      ),
    );
  }
}
