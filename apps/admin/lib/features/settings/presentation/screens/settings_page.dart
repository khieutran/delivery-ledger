import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../../../shared/widgets/men_lam.dart';
import '../../data/settings_repository.dart';
import '../../data/wage_rates_repository.dart';
import '../widgets/bank_account_panel.dart';
import '../widgets/wage_rates_panel.dart';

/// Cài đặt công ty: tên, địa chỉ xuất phát của tuyến và ngưỡng cảnh báo sát giờ.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.repository, required this.wageRates, this.today});

  final SettingsRepository repository;

  /// Bảng giá công giao (Phase 6 US5).
  final WageRatesRepository wageRates;

  /// Hôm nay; test truyền vào để cố định.
  final DateTime? today;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _phone = TextEditingController();

  /// Lỗi máy chủ trả cho ô số điện thoại (`field: phone`), hiện ngay dưới ô.
  String? _phoneError;
  final _near = TextEditingController();
  final _late = TextEditingController();
  CompanySettings? _current;
  String? _loadError;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    _phone.dispose();
    _near.dispose();
    _late.dispose();
    super.dispose();
  }

  String _messageOf(Object error) =>
      error is ApiException ? error.message : 'Không kết nối được máy chủ, vui lòng thử lại';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      _show(await widget.repository.get());
    } catch (error) {
      if (mounted) setState(() => _loadError = _messageOf(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _show(CompanySettings value) {
    _current = value;
    _name.text = value.name;
    _address.text = value.address;
    _phone.text = value.phone;
    _near.text = '${value.nearMinutes}';
    _late.text = '${value.lateMinutes}';
  }

  /// Lưu tài khoản nhận tiền cùng các giá trị công ty đang lưu (không lấy chữ đang gõ dở ở mục trên).
  Future<void> _saveBank(({String bin, String account, String name}) bank) async {
    final current = _current!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await widget.repository.save(
        name: current.name,
        address: current.address,
        nearMinutes: current.nearMinutes,
        lateMinutes: current.lateMinutes,
        bank: bank,
      );
      if (!mounted) return;
      setState(() => _current = saved);
      messenger.showSnackBar(const SnackBar(content: Text('Đã lưu tài khoản nhận tiền')));
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(_messageOf(error))));
    }
  }

  Future<void> _save() async {
    setState(() => _phoneError = null);
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await widget.repository.save(
        name: _name.text.trim(),
        address: _address.text.trim(),
        nearMinutes: int.parse(_near.text.trim()),
        lateMinutes: int.parse(_late.text.trim()),
        phone: _phone.text.trim(),
      );
      if (!mounted) return;
      setState(() => _show(saved));
      messenger.showSnackBar(const SnackBar(content: Text('Đã lưu cài đặt')));
    } on ApiException catch (error) {
      if (error.field == 'phone') {
        if (mounted) setState(() => _phoneError = error.message);
      } else {
        messenger.showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(_messageOf(error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const framePadding = EdgeInsets.fromLTRB(24, 20, 24, 22);
    final company = DoubleRuleFrame(
      key: const Key('settings-company'),
      title: 'Công ty',
      padding: framePadding,
      child: _body(),
    );
    final bank = DoubleRuleFrame(
      key: const Key('settings-bank-panel'),
      title: 'Tài khoản nhận tiền',
      padding: framePadding,
      child: _current != null
          ? BankAccountPanel(settings: _current!, onSave: _saveBank)
          : _loading
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          : const Text('Chưa tải được cài đặt, bấm Thử lại ở mục Công ty', style: TextStyle(color: AdminColors.muted)),
    );
    final rates = DoubleRuleFrame(
      key: const Key('settings-rates'),
      title: 'Bảng giá công giao',
      padding: framePadding,
      child: WageRatesPanel(repository: widget.wageRates, today: widget.today),
    );
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        const PageHeader(
          title: 'Cài đặt',
          subtitle: 'Thông tin công ty, tài khoản nhận chuyển khoản và bảng giá công giao',
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Align(
            alignment: Alignment.topLeft,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: LayoutBuilder(
                // Đủ rộng: Công ty và Tài khoản nhận tiền cạnh nhau, Bảng giá công trải ngang bên dưới.
                builder: (context, constraints) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (constraints.maxWidth >= 960)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: company),
                          const SizedBox(width: 20),
                          Expanded(child: bank),
                        ],
                      )
                    else ...[
                      company,
                      const SizedBox(height: 20),
                      bank,
                    ],
                    const SizedBox(height: 20),
                    rates,
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(
        child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
      );
    }
    if (_loadError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_loadError!, style: const TextStyle(color: AdminColors.son)),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Thử lại')),
        ],
      );
    }
    final current = _current!;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('settings-name'),
            controller: _name,
            decoration: const InputDecoration(labelText: 'Tên công ty'),
            validator: (value) => (value ?? '').trim().length > 120 ? 'Tên tối đa 120 ký tự' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('settings-address'),
            controller: _address,
            minLines: 1,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Địa chỉ công ty',
              helperText: 'Ghi đủ số nhà, đường, quận để bản đồ tìm đúng',
            ),
            validator: (value) {
              final length = (value ?? '').trim().length;
              return length < 3 || length > 300 ? 'Địa chỉ từ 3 tới 300 ký tự' : null;
            },
          ),
          const SizedBox(height: 14),
          TextFormField(
            key: const Key('settings-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Số điện thoại công ty',
              helperText: 'Nhân viên bấm gọi được từ tab Khác > Công ty. Để trống nếu chưa có.',
              helperMaxLines: 2,
            ),
            forceErrorText: _phoneError,
            validator: (value) {
              final digits = (value ?? '').replaceAll(RegExp(r'[\s.-]'), '');
              if (digits.isEmpty) return null;
              return RegExp(r'^0\d{9}$').hasMatch(digits) ? null : 'Số điện thoại cần 10 chữ số, bắt đầu bằng 0';
            },
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  key: const Key('settings-near'),
                  controller: _near,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Ngưỡng sát giờ (phút)',
                    helperText: 'Hai đơn liền nhau cách dưới ngưỡng này thì cảnh báo Sát giờ',
                    helperMaxLines: 3,
                  ),
                  validator: (value) {
                    final minutes = int.tryParse((value ?? '').trim());
                    return minutes == null || minutes < 15 || minutes > 240 ? 'Từ 15 tới 240 phút' : null;
                  },
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: TextFormField(
                  key: const Key('settings-late'),
                  controller: _late,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Cảnh báo trễ trước giờ hẹn (phút)',
                    helperText: 'Chưa tới nơi khi còn chừng này phút thì nhắc nhân viên và đánh dấu Sắp trễ',
                    helperMaxLines: 3,
                  ),
                  validator: (value) {
                    final minutes = int.tryParse((value ?? '').trim());
                    return minutes == null || minutes < 10 || minutes > 120 ? 'Từ 10 tới 120 phút' : null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            current.updatedBy == null || current.updatedAt == null
                ? 'Chưa ai sửa cài đặt'
                : '${current.updatedBy} sửa lúc ${_vnTime(current.updatedAt!)}',
            style: const TextStyle(fontSize: 13, color: AdminColors.muted),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              key: const Key('settings-save'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Đang lưu…' : 'Lưu cài đặt'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Giờ Việt Nam (UTC+7), không theo múi giờ của máy.
String _vnTime(DateTime time) {
  final vn = time.toUtc().add(const Duration(hours: 7));
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(vn.day)}/${two(vn.month)}/${vn.year} ${two(vn.hour)}:${two(vn.minute)}';
}
