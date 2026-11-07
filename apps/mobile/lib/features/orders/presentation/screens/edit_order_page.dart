import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../data/models/order_model.dart';
import '../controllers/delivery_viewmodel.dart';
import '../order_stage.dart';
import '../widgets/order_form.dart';

/// Sửa đơn chưa giao. Trả về đơn đã sửa khi lưu xong.
class EditOrderPage extends StatefulWidget {
  const EditOrderPage({super.key, required this.order});

  final OrderModel order;

  @override
  State<EditOrderPage> createState() => _EditOrderPageState();
}

class _EditOrderPageState extends State<EditOrderPage> {
  static const _statuses = [
    (OrderModel.statusPending, 'Chờ giao'),
    (OrderModel.statusConfirmed, 'Đang giao'),
    (OrderModel.statusCancelled, 'Đã hủy'),
  ];

  late final _form = OrderFormController(order: widget.order);
  late String _status = OrderStage.of(widget.order) == OrderStage.shipping
      ? OrderModel.statusConfirmed
      : OrderModel.statusPending;
  bool _saving = false;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.validate()) return;
    setState(() => _saving = true);
    final updated = _form.applyTo(widget.order, status: _status);
    final saved = await context.read<DeliveryViewModel>().updateOrder(updated);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      Navigator.pop(context, updated);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không thể lưu đơn, vui lòng thử lại')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sửa đơn')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OrderForm(controller: _form),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (status, label) in _statuses)
                        ChoiceChip(
                          label: Text(label),
                          selected: _status == status,
                          onSelected: (_) => setState(() => _status = status),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                key: const Key('edit-save'),
                onPressed: _saving ? null : _save,
                child: const Text('Lưu thay đổi'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
