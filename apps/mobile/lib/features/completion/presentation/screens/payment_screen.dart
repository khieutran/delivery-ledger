import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../assigned_orders/data/courier_order.dart';
import '../../../assigned_orders/data/photo_taker.dart';
import '../../data/completion_draft.dart';
import '../controllers/completion_controller.dart';
import 'report_photos_screen.dart';

/// Thanh toán khi hoàn thành đơn: tiền mặt, chuyển khoản qua VietQR, hoặc không thu thêm (specs/011 US1).
/// Mọi số tiền do máy chủ tính; màn chỉ hiển thị và điền sẵn.
class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key, required this.controller, required this.order});

  final CompletionController controller;
  final CourierOrder order;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  late final _cash = TextEditingController(text: _digits(widget.order.dueVnd));
  final _note = TextEditingController();
  String? _method;
  bool _submitting = false;

  CourierOrder get _order => widget.order;
  bool get _paid => _order.dueVnd == 0;

  static String _digits(int amount) => Vnd.format(amount).replaceAll('đ', '');

  @override
  void initState() {
    super.initState();
    if (_paid) _method = 'NONE';
    unawaited(widget.controller.loadAccount());
  }

  @override
  void dispose() {
    _cash.dispose();
    _note.dispose();
    super.dispose();
  }

  int? get _cashVnd => Vnd.parse(_cash.text);
  bool get _cashDiffers => _cashVnd != _order.dueVnd;

  bool _ready(CompletionDraft draft, PaymentAccount? account) => switch (_method) {
    'NONE' => _paid,
    'CASH' => _cashVnd != null && (!_cashDiffers || _note.text.trim().isNotEmpty),
    'TRANSFER' => account != null && draft.photos.containsKey(PhotoSlot.transfer),
    _ => false,
  };

  Future<void> _confirm() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Xác nhận hoàn thành đơn ${_order.code}?'),
        content: const Text('Sau khi xác nhận không sửa được ảnh và thanh toán trên app.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Quay lại')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hoàn thành')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _submitting = true);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await widget.controller.submit(_order, method: _method!, cashVnd: _cashVnd ?? 0, note: _note.text);
    messenger.showSnackBar(SnackBar(content: Text('Đã hoàn thành đơn ${_order.code}.')));
    navigator.popUntil((route) => route.isFirst);
  }

  Future<void> _takeTransfer() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.controller.takePhoto(_order.id, PhotoSlot.transfer);
    } on CameraUnavailable catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Thanh toán · ${_order.code}')),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final draft = widget.controller.draftOf(_order.id);
          final account = widget.controller.account;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              _amounts(),
              const SizedBox(height: 16),
              const Text('Khách trả bằng', style: TextStyle(color: AppPalette.ink, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _paid
                    ? [_choice('pay-none', 'NONE', 'Không thu thêm', Icons.check_circle_outline)]
                    : [
                        _choice('pay-cash', 'CASH', 'Tiền mặt', Icons.payments_outlined),
                        _choice(
                          'pay-transfer',
                          'TRANSFER',
                          'Chuyển khoản',
                          Icons.qr_code_2,
                          enabled: account != null,
                        ),
                      ],
              ),
              if (!_paid && account == null) ...[
                const SizedBox(height: 6),
                const Text(
                  'Công ty chưa cài tài khoản nhận tiền',
                  style: TextStyle(color: AppPalette.muted, fontSize: 14),
                ),
              ],
              const SizedBox(height: 16),
              if (_method == 'CASH') ..._cashFields(),
              if (_method == 'TRANSFER' && account != null) ..._transfer(draft, account),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('complete-confirm'),
                onPressed: !_submitting && _ready(draft, account) ? _confirm : null,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: const Text('Xác nhận hoàn thành'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _amounts() {
    Widget row(String label, int amount, {Key? key, bool strong = false}) => Padding(
      key: key,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppPalette.muted, fontSize: 15))),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                Vnd.format(amount),
                style: TextStyle(
                  color: AppPalette.ink,
                  fontSize: strong ? 20 : 16,
                  fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppPalette.paperEdge, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          row('Giá đơn', _order.priceVnd),
          row('Đã cọc', _order.depositVnd),
          const Divider(),
          row('Còn phải thu', _order.dueVnd, key: const Key('due-amount'), strong: true),
        ],
      ),
    );
  }

  Widget _choice(String key, String method, String label, IconData icon, {bool enabled = true}) => ChoiceChip(
    key: Key(key),
    avatar: Icon(icon, size: 20),
    label: Text(label),
    selected: _method == method,
    onSelected: enabled ? (_) => setState(() => _method = method) : null,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    labelStyle: const TextStyle(fontSize: 16),
  );

  List<Widget> _cashFields() => [
    TextField(
      key: const Key('cash-amount'),
      controller: _cash,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.]'))],
      onChanged: (_) => setState(() {}),
      decoration: const InputDecoration(labelText: 'Tiền mặt đã nhận', suffixText: 'đ', border: OutlineInputBorder()),
    ),
    if (_cashDiffers) ...[
      const SizedBox(height: 12),
      TextField(
        key: const Key('cash-note'),
        controller: _note,
        maxLength: 200,
        onChanged: (_) => setState(() {}),
        decoration: const InputDecoration(
          labelText: 'Lý do khác số còn phải thu',
          hintText: 'Ví dụ: khách trả thiếu 50.000đ',
          border: OutlineInputBorder(),
        ),
      ),
    ],
  ];

  List<Widget> _transfer(CompletionDraft draft, PaymentAccount account) => [
    VietQrView(
      bin: account.bankBin,
      account: account.account,
      accountName: account.accountName,
      amountVnd: _order.dueVnd,
      content: _order.code,
    ),
    const SizedBox(height: 16),
    const Text(
      'Chụp màn hình chuyển khoản thành công trên điện thoại của khách',
      style: TextStyle(color: AppPalette.ink, fontSize: 15, fontWeight: FontWeight.w600),
    ),
    const SizedBox(height: 8),
    Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 200,
        child: PhotoSlotTile(
          slot: PhotoSlot.transfer,
          photo: draft.photos[PhotoSlot.transfer],
          required: true,
          onTap: _takeTransfer,
        ),
      ),
    ),
  ];
}
