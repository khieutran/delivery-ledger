import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../shared/widgets/admin_panel.dart';
import '../../data/order_models.dart';
import '../../data/orders_repository.dart';
import '../controllers/orders_controller.dart';
import '../widgets/orders_filter_bar.dart';
import '../widgets/orders_table.dart';

/// Danh sách đơn: lọc theo quận/huyện, ngày, trạng thái; chọn nhiều đơn.
class OrdersPage extends StatefulWidget {
  const OrdersPage({
    super.key,
    required this.repository,
    required this.onImport,
    required this.onCreate,
    required this.onOpen,
    this.controller,
  });

  final OrdersRepository repository;
  final VoidCallback onImport;
  final VoidCallback onCreate;
  final ValueChanged<OrderSummary> onOpen;

  /// Truyền vào khi nơi khác cần tải lại danh sách, ví dụ sau khi nhập file.
  final OrdersController? controller;

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late final _controller = widget.controller ?? OrdersController(widget.repository);

  @override
  void initState() {
    super.initState();
    _controller.load();
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  Widget _body() {
    final page = _controller.page;
    if (page == null) {
      return SizedBox(
        height: 320,
        child: LoadView(error: _controller.error, onRetry: _controller.load),
      );
    }
    if (_controller.error != null) {
      return SizedBox(
        height: 240,
        child: LoadView(error: _controller.error, onRetry: _controller.load),
      );
    }
    if (page.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Text('Chưa có đơn nào', style: TextStyle(fontSize: 16, color: AppPalette.muted)),
        ),
      );
    }
    return OrdersTable(
      orders: page.items,
      selected: _controller.selected,
      allSelected: _controller.allSelected,
      onToggle: _controller.toggleSelected,
      onToggleAll: _controller.toggleAll,
      onOpen: widget.onOpen,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final count = _controller.page?.items.length ?? 0;
        final selected = _controller.selected.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  PageHeader(
                    title: 'Đơn hàng',
                    subtitle: '$count đơn',
                    actions: [
                      OutlinedButton.icon(
                        key: const Key('open-import'),
                        onPressed: widget.onImport,
                        icon: const Icon(Icons.upload_file_outlined),
                        label: const Text('Nhập Excel'),
                      ),
                      FilledButton.icon(
                        key: const Key('open-create'),
                        onPressed: widget.onCreate,
                        icon: const Icon(Icons.add),
                        label: const Text('Tạo đơn'),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: AdminPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          OrdersFilterBar(controller: _controller),
                          if (_controller.loading) const LinearProgressIndicator(minHeight: 2),
                          _body(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (selected > 0)
              Material(
                color: AppPalette.skyBottom,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Wrap(
                      spacing: 16,
                      runSpacing: 4,
                      children: [
                        Text(
                          'Đã chọn $selected đơn',
                          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        Text(
                          'Tổng ${Vnd.format(_controller.selectedTotal)}',
                          style: const TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
