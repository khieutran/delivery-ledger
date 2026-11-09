import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/formatters.dart';
import '../../../../shared/widgets/state_view.dart';
import '../../data/courier_order.dart';
import '../controllers/assigned_orders_controller.dart';
import '../widgets/assigned_order_card.dart';
import '../widgets/orders_header.dart';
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
    final assigned = state.orders.where((order) => order.status == 'ASSIGNED').length;
    final contacted = state.orders.where((order) => order.status == 'CONTACTED').length;
    final notReached = state.orders.where((order) => order.status == 'ASSIGNED' && order.failedContactCount > 0).length;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OrdersHeader(
            date: selectedDate,
            assigned: assigned,
            contacted: contacted,
            notReached: notReached,
            onPickDate: _pickDate,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text('Đơn hàng', style: brandSerif(fontSize: 26, color: AppPalette.ink)),
                ),
                if (selectedDate != null)
                  TextButton(
                    key: const Key('all-days'),
                    onPressed: () => setState(() {
                      selectedDate = null;
                      state.refresh();
                    }),
                    style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                    child: const Text('Mọi ngày'),
                  ),
                IconButton(
                  tooltip: 'Làm mới đơn',
                  icon: const Icon(Icons.refresh),
                  onPressed: () => state.refresh(date: selectedDate),
                ),
              ],
            ),
          ),
          if (state.isCached && state.fetchedAt != null)
            _Notice(icon: Icons.cloud_off_outlined, text: 'Đang xem dữ liệu lúc ${_cacheTime(state.fetchedAt!)}'),
          for (final id in state.rejectedOrders)
            _Notice(
              icon: Icons.info_outline,
              text: 'Đơn $id không còn thuộc về bạn hoặc đã hủy; kết quả chờ gửi đã được bỏ.',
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
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                            itemCount: dates.length,
                            itemBuilder: (context, index) {
                              final date = dates[index];
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                                    child: Text(
                                      '${formatDate(date)} · ${LunarDate.fromSolar(date).label}',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppPalette.muted,
                                      ),
                                    ),
                                  ),
                                  for (final order in grouped[date]!)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: AssignedOrderCard(
                                        order: order,
                                        pending: state.queue?.hasPending(order.id) ?? false,
                                        pendingContacts:
                                            state.queue?.pending.where((item) => item.orderId == order.id).toList() ??
                                            [],
                                        onTap: () => _open(order),
                                      ),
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

  Future<void> _open(CourierOrder order) async {
    final state = widget.controller;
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
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Xem đơn ngày',
    );
    if (picked == null || !mounted) return;
    setState(() => selectedDate = picked);
    widget.controller.refresh(date: picked);
  }

  String _cacheTime(DateTime utc) {
    final local = utc.toUtc().add(const Duration(hours: 7));
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')} '
        '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}';
  }
}

/// Dòng báo nhỏ dưới tiêu đề: đang xem dữ liệu cũ, đơn bị lấy lại.
class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppPalette.noticeSurface, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppPalette.noticeText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(color: AppPalette.noticeText, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
