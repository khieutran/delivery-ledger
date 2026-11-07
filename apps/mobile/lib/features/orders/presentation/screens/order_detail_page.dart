import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/app_theme.dart';
import '../../../../core/utils/fee_calculator.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../data/models/order_model.dart';
import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/gradient_header.dart';
import '../controllers/delivery_viewmodel.dart';
import '../order_stage.dart';
import '../widgets/info_row.dart';
import '../widgets/order_card.dart';
import '../widgets/photo_slots.dart';
import '../widgets/pricing_card.dart';
import 'edit_order_page.dart';

class OrderDetailPage extends StatefulWidget {
  const OrderDetailPage({super.key, required this.order, required this.customerName, this.dial = PhoneLauncher.dial});

  final OrderModel order;
  final String customerName;
  final Future<void> Function(String number) dial;

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  final _distance = TextEditingController();
  final _tip = TextEditingController();

  late OrderModel _order = widget.order;
  late String _customerName = widget.customerName;
  int _sequence = 1;
  double _savedDistance = 0;
  int _savedTip = 0;
  String? _distanceError;
  bool _saving = false;

  OrderStage get _stage => OrderStage.of(_order);

  double? get _enteredDistance => double.tryParse(_distance.text.trim().replaceAll(',', '.'));
  int get _enteredTip => int.tryParse(_tip.text.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPricing());
  }

  @override
  void dispose() {
    _distance.dispose();
    _tip.dispose();
    super.dispose();
  }

  /// Đơn đã giao hiện số đã lưu, đơn chưa giao hiện tiền đơn dự kiến.
  Future<void> _loadPricing() async {
    final viewModel = context.read<DeliveryViewModel>();
    final delivery = await viewModel.getDelivery(_order.id!);
    final saved = _stage == OrderStage.done && delivery != null;
    final sequence = saved ? delivery.orderSequence : await viewModel.nextOrderSequence(_order.ceremonyDate);
    if (!mounted) return;
    setState(() {
      _sequence = sequence;
      if (saved) {
        _savedDistance = delivery.distanceKm;
        _savedTip = delivery.tip;
      }
    });
  }

  Future<void> _edit() async {
    final updated = await Navigator.push<OrderModel>(
      context,
      MaterialPageRoute(builder: (_) => EditOrderPage(order: _order)),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _order = updated;
      _customerName = updated.snapshotCustomerName ?? _customerName;
    });
  }

  Future<void> _complete() async {
    final distance = _enteredDistance;
    if (distance == null || distance < 0) {
      setState(() => _distanceError = 'Vui lòng nhập số km');
      return;
    }
    setState(() => _distanceError = null);

    final total =
        FeeCalculator.calculateOrderFee(_sequence) + FeeCalculator.calculateDistanceFee(distance) + _enteredTip;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hoàn thành đơn?'),
        content: Text('Khách hàng: $_customerName\nTổng thu nhập: ${FeeCalculator.formatCurrency(total)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xác nhận')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    final saved = await context.read<DeliveryViewModel>().completeDelivery(
      order: _order,
      distanceKm: distance,
      tip: _enteredTip,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved) {
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Không thể lưu đơn, vui lòng thử lại')));
    }
  }

  Widget _buildHeader() {
    return GradientHeader(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Trở về',
                color: Colors.white,
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
              const Spacer(),
              if (_stage.isOpen)
                IconButton(
                  key: const Key('order-edit'),
                  tooltip: 'Sửa đơn',
                  color: Colors.white,
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: _edit,
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_customerName, style: brandSerif(fontSize: 34, color: Colors.white, height: 1.15)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OrderStatusBadge(stage: _stage, onDark: true),
                    Text(formatDate(_order.ceremonyDate), style: const TextStyle(color: Colors.white, fontSize: 15)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhone(String phone) {
    return InkWell(
      key: const Key('order-phone'),
      onTap: () => widget.dial(phone),
      borderRadius: BorderRadius.circular(10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            const Icon(Icons.phone_outlined, size: 20, color: AppPalette.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                phone,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppPalette.primary),
              ),
            ),
            const Text(
              'Gọi',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppPalette.primary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfo() {
    final phone = _order.snapshotPhoneNumber ?? '';
    return SectionCard(
      title: 'Thông tin đơn',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (phone.isNotEmpty) _buildPhone(phone),
          InfoRow(icon: Icons.place_outlined, label: 'Địa chỉ', value: _order.ceremonyAddress),
          InfoRow(icon: Icons.inventory_2_outlined, label: 'Gói', value: _order.snapshotTemplateName),
          InfoRow(icon: Icons.schedule, label: 'Giờ có mặt', value: _order.ceremonyTime),
          InfoRow(
            icon: Icons.sell_outlined,
            label: 'Giá',
            value: FeeCalculator.formatCurrency(_order.totalPrice),
            valueColor: CourierColors.money,
          ),
          if (_order.deposit > 0)
            InfoRow(
              icon: Icons.savings_outlined,
              label: 'Đã cọc',
              value: FeeCalculator.formatCurrency(_order.deposit),
              valueColor: CourierColors.deposit,
            ),
          if (_order.importantNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: CourierColors.noteSurface, borderRadius: BorderRadius.circular(12)),
              child: Text(
                _order.importantNote,
                style: const TextStyle(color: CourierColors.note, fontSize: 15, height: 1.35),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _padded(Widget child) {
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: child);
  }

  @override
  Widget build(BuildContext context) {
    final open = _stage.isOpen;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                _buildHeader(),
                const SizedBox(height: 16),
                _padded(_buildInfo()),
                const SizedBox(height: 12),
                _padded(PhotoSlots(enabled: open)),
                if (_stage != OrderStage.cancelled) ...[
                  const SizedBox(height: 12),
                  _padded(
                    PricingCard(
                      editable: open,
                      sequence: _sequence,
                      distanceKm: open ? (_enteredDistance ?? 0) : _savedDistance,
                      tip: open ? _enteredTip : _savedTip,
                      distanceController: _distance,
                      tipController: _tip,
                      distanceError: _distanceError,
                      onChanged: () => setState(() {}),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (open)
            ColoredBox(
              color: AppPalette.surface,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: FilledButton(
                    key: const Key('order-complete'),
                    onPressed: _saving ? null : _complete,
                    style: FilledButton.styleFrom(backgroundColor: CourierColors.complete),
                    child: const Text('Hoàn thành đơn'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
