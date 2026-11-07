import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../data/models/order_model.dart';
import '../../../../shared/widgets/state_view.dart';
import '../controllers/delivery_viewmodel.dart';
import '../order_stage.dart';
import '../widgets/day_header.dart';
import '../widgets/order_card.dart';
import '../widgets/shift_bar.dart';
import 'add_order_page.dart';
import 'edit_order_page.dart';
import 'order_detail_page.dart';

class OrderListPage extends StatefulWidget {
  const OrderListPage({super.key});

  @override
  State<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends State<OrderListPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<DeliveryViewModel>().initialize();
    });
  }

  int _count(DeliveryViewModel viewModel, OrderStage stage) {
    return viewModel.orders.where((order) => OrderStage.of(order) == stage).length;
  }

  Future<void> _pickDate(DeliveryViewModel viewModel) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: viewModel.selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) await viewModel.selectDate(picked);
  }

  Future<void> _addOrder() async {
    final added = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const AddOrderPage()));
    if (added == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Đơn hàng đã được lưu')));
    }
  }

  void _openOrder(OrderModel order, String customerName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailPage(order: order, customerName: customerName),
      ),
    );
  }

  void _editOrder(OrderModel order) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => EditOrderPage(order: order)));
  }

  Future<void> _start(DeliveryViewModel viewModel, int pending) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bắt đầu giao hàng?'),
        content: Text('Bạn có $pending đơn chờ giao.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Bắt đầu')),
        ],
      ),
    );
    if (confirmed == true) await viewModel.startDeliveries();
  }

  /// Kết thúc không tự hoàn thành đơn, vì mỗi đơn cần km và tip để tính đúng thu nhập.
  Future<void> _end(int shipping) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Chưa thể kết thúc'),
        content: Text('Còn $shipping đơn đang giao. Hãy mở từng đơn, nhập km và tip rồi bấm Hoàn thành đơn.'),
        actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Đã hiểu'))],
      ),
    );
  }

  Widget _buildBody(DeliveryViewModel viewModel) {
    if (viewModel.hasError) {
      return StateView.error(
        message: viewModel.errorMessage ?? 'Không thể tải đơn hàng',
        onRetry: viewModel.loadOrders,
      );
    }
    if (viewModel.isLoading && !viewModel.hasOrders) return const StateView.loading();
    if (!viewModel.hasOrders) {
      return StateView.empty(
        icon: Icons.inbox_outlined,
        title: 'Chưa có đơn hàng',
        message: 'Thêm đơn mới để bắt đầu giao hàng',
        actionLabel: 'Thêm đơn đầu tiên',
        onAction: _addOrder,
      );
    }
    return RefreshIndicator(
      onRefresh: viewModel.loadOrders,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: viewModel.orders.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final order = viewModel.orders[index];
          final customerName = viewModel.customerNameOf(order);
          return OrderCard(
            order: order,
            customerName: customerName,
            onTap: () => _openOrder(order, customerName),
            onLongPress: OrderStage.of(order).isOpen ? () => _editOrder(order) : null,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DeliveryViewModel>();
    final shipping = _count(viewModel, OrderStage.shipping);
    final pending = _count(viewModel, OrderStage.pending);
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DayHeader(
            date: viewModel.selectedDate,
            done: _count(viewModel, OrderStage.done),
            shipping: shipping,
            pending: pending,
            onPickDate: () => _pickDate(viewModel),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text('Đơn hàng', style: brandSerif(fontSize: 26, color: AppPalette.ink)),
                ),
                TextButton.icon(
                  key: const Key('add-order'),
                  onPressed: _addOrder,
                  style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm đơn', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody(viewModel)),
          ShiftBar(
            shipping: shipping,
            pending: pending,
            onStart: () => _start(viewModel, pending),
            onEnd: () => _end(shipping),
          ),
        ],
      ),
    );
  }
}
