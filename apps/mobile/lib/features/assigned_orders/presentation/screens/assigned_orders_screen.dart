import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../data/courier_order.dart';
import '../controllers/assigned_orders_controller.dart';
import '../widgets/assigned_order_card.dart';
import 'assigned_order_detail_screen.dart';

class AssignedOrdersScreen extends StatefulWidget {
  const AssignedOrdersScreen({super.key, required this.controller, this.initialDate});
  final AssignedOrdersController controller;
  final DateTime? initialDate;
  @override
  State<AssignedOrdersScreen> createState() => _AssignedOrdersScreenState();
}

class _AssignedOrdersScreenState extends State<AssignedOrdersScreen> with WidgetsBindingObserver {
  DateTime? selectedDate;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    selectedDate = widget.initialDate;
    widget.controller.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.controller.refresh(date: selectedDate));
  }

  @override
  void didUpdateWidget(covariant AssignedOrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
      widget.controller.refresh(date: selectedDate);
    }
    if (oldWidget.initialDate != widget.initialDate) {
      selectedDate = widget.initialDate;
      widget.controller.refresh(date: selectedDate);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.controller.refresh(date: selectedDate);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller;
    final grouped = <DateTime, List<CourierOrder>>{};
    for (final order in state.orders) {
      final date = DateTime(order.ceremonyDate.year, order.ceremonyDate.month, order.ceremonyDate.day);
      (grouped[date] ??= []).add(order);
    }
    final dates = grouped.keys.toList()..sort();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đơn được chia'),
        actions: [
          IconButton(
            tooltip: 'Làm mới đơn',
            icon: const Icon(Icons.refresh),
            onPressed: () => state.refresh(date: selectedDate),
          ),
        ],
      ),
      body: Column(
        children: [
          if (selectedDate != null)
            Padding(
              padding: const EdgeInsets.all(8),
              child: InputChip(
                label: Text('Ngày ${formatDate(selectedDate!)}'),
                deleteButtonTooltipMessage: 'Bỏ lọc ngày',
                onDeleted: () => setState(() {
                  selectedDate = null;
                  state.refresh();
                }),
              ),
            ),
          if (state.isCached && state.fetchedAt != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text('Đang xem dữ liệu lúc ${_cacheTime(state.fetchedAt!)}', textAlign: TextAlign.center),
            ),
          for (final id in state.rejectedOrders)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'Đơn $id không còn thuộc về bạn hoặc đã hủy; '
                'kết quả chờ gửi đã được bỏ.',
              ),
            ),
          Expanded(
            child: state.loading && state.orders.isEmpty
                ? const StateView.loading()
                : state.error != null && state.orders.isEmpty
                ? StateView.error(message: 'Không tải được đơn. Kiểm tra kết nối rồi thử lại.', onRetry: state.refresh)
                : RefreshIndicator(
                    onRefresh: () => state.refresh(date: selectedDate),
                    child: dates.isEmpty
                        ? ListView(
                            children: [
                              SizedBox(
                                height: MediaQuery.sizeOf(context).height * .45,
                                child: StateView.empty(
                                  icon: Icons.inbox_outlined,
                                  title: 'Chưa có đơn được chia',
                                  message: 'Kéo xuống để tải lại.',
                                  actionLabel: 'Thử lại',
                                  onAction: state.refresh,
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            itemCount: dates.length,
                            itemBuilder: (context, index) {
                              final date = dates[index];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
                                    child: Text(
                                      '${formatDate(date)} · ${LunarDate.fromSolar(date).label}',
                                      style: Theme.of(context).textTheme.titleMedium,
                                    ),
                                  ),
                                  for (final order in grouped[date]!)
                                    AssignedOrderCard(
                                      order: order,
                                      pending: state.queue?.hasPending(order.id) ?? false,
                                      pendingContacts:
                                          state.queue?.pending.where((item) => item.orderId == order.id).toList() ?? [],
                                      onTap: () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute<void>(
                                            builder: (_) => AssignedOrderDetailScreen(order: order, queue: state.queue),
                                          ),
                                        );
                                        if (mounted) {
                                          setState(() {});
                                          state.refresh(date: selectedDate);
                                        }
                                      },
                                    ),
                                ],
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  String _cacheTime(DateTime utc) {
    final local = utc.toUtc().add(const Duration(hours: 7));
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')} '
        '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
  }
}
