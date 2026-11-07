import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../controllers/delivery_viewmodel.dart';
import '../widgets/order_form.dart';
import '../widgets/order_preview.dart';

/// Thêm đơn bằng cách dán tin nhắn hoặc nhập tay. Trả về true khi đã lưu.
class AddOrderPage extends StatefulWidget {
  const AddOrderPage({super.key});

  @override
  State<AddOrderPage> createState() => _AddOrderPageState();
}

class _AddOrderPageState extends State<AddOrderPage> {
  final _text = TextEditingController();
  final _form = OrderFormController();
  bool _manual = false;
  bool _saving = false;

  bool get _dirty => _text.text.isNotEmpty || _form.hasContent;

  @override
  void initState() {
    super.initState();
    for (final field in [_text, ..._form.fields]) {
      field.addListener(_onChanged);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<DeliveryViewModel>().clearParsedOrder();
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _form.dispose();
    super.dispose();
  }

  void _onChanged() => setState(() {});

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bỏ đơn đang nhập?'),
        content: const Text('Nội dung vừa nhập sẽ không được lưu.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Bỏ đơn')),
          FilledButton(onPressed: () => Navigator.pop(context, false), child: const Text('Nhập tiếp')),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  Future<void> _finish(Future<bool> Function() save) async {
    setState(() => _saving = true);
    final saved = await save();
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Không thể lưu đơn hàng, vui lòng thử lại')));
    }
  }

  Future<void> _saveManual(DeliveryViewModel viewModel) async {
    if (!_form.validate()) return;
    final order = _form.toNewOrder();
    await _finish(() async {
      final saved = await viewModel.saveOrder(order);
      if (saved) await viewModel.selectDate(order.ceremonyDate);
      return saved;
    });
  }

  Widget _bottomBar(List<Widget> children) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const SizedBox(width: 12),
              Expanded(child: child),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaste(DeliveryViewModel viewModel) {
    final error = viewModel.parseError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              key: const Key('add-text'),
              controller: _text,
              expands: true,
              maxLines: null,
              textAlignVertical: TextAlignVertical.top,
              decoration: const InputDecoration(
                hintText: 'Dán tin nhắn xác nhận đơn vào đây',
                alignLabelWithHint: true,
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            key: const Key('add-text-error'),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(error, style: const TextStyle(color: CourierColors.note, fontSize: 14, height: 1.35)),
          ),
        _bottomBar([
          FilledButton(
            key: const Key('add-parse'),
            onPressed: () => viewModel.parseOrderText(_text.text),
            child: const Text('Phân tích'),
          ),
        ]),
      ],
    );
  }

  Widget _buildPreview(DeliveryViewModel viewModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Icon(Icons.check_circle, size: 20, color: CourierColors.money),
                    SizedBox(width: 6),
                    Text(
                      'Phân tích thành công',
                      style: TextStyle(color: CourierColors.money, fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              OrderPreview(order: viewModel.parsedOrder!),
            ],
          ),
        ),
        _bottomBar([
          OutlinedButton(onPressed: viewModel.clearParsedOrder, child: const Text('Sửa lại')),
          FilledButton(
            key: const Key('add-save'),
            onPressed: _saving ? null : () => _finish(viewModel.saveParsedOrder),
            child: const Text('Lưu đơn'),
          ),
        ]),
      ],
    );
  }

  Widget _buildManual(DeliveryViewModel viewModel) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: OrderForm(controller: _form),
          ),
        ),
        _bottomBar([
          FilledButton(
            key: const Key('add-save'),
            onPressed: _saving ? null : () => _saveManual(viewModel),
            child: const Text('Lưu đơn'),
          ),
        ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DeliveryViewModel>();
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Thêm đơn')),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: _ModeSwitch(manual: _manual, onChanged: (manual) => setState(() => _manual = manual)),
            ),
            Expanded(
              child: _manual
                  ? _buildManual(viewModel)
                  : viewModel.parsedOrder != null
                  ? _buildPreview(viewModel)
                  : _buildPaste(viewModel),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.manual, required this.onChanged});

  final bool manual;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: CourierColors.line, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          _ModeButton(
            key: const Key('add-mode-paste'),
            label: 'Dán văn bản',
            selected: !manual,
            onTap: () => onChanged(false),
          ),
          _ModeButton(
            key: const Key('add-mode-manual'),
            label: 'Nhập tay',
            selected: manual,
            onTap: () => onChanged(true),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        selected: selected,
        child: Material(
          color: selected ? AppPalette.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppPalette.primary : AppPalette.muted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
