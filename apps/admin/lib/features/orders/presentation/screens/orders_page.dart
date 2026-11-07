import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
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
          child: Text('Chưa có đơn nào', style: TextStyle(fontSize: 16, color: AdminColors.muted)),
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
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 4, 28, 16),
                  child: _SelectionBar(
                    count: selected,
                    total: _controller.selectedTotal,
                    onClear: _controller.clearSelection,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Thanh đơn đang chọn màu vàng thếp, tách hẳn khỏi tông xanh của thanh bên.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.count, required this.total, required this.onClear});

  final int count;
  final int total;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('selection-bar'),
      padding: const EdgeInsets.fromLTRB(22, 10, 12, 10),
      decoration: BoxDecoration(
        color: AdminColors.kim,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminColors.kimEdge),
        boxShadow: const [BoxShadow(color: Color(0x4018233B), blurRadius: 30, offset: Offset(0, 10))],
      ),
      child: Wrap(
        spacing: 18,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('Đã chọn $count đơn', style: brandSerif(fontSize: 26, color: AdminColors.ink)),
          Text(
            'Tổng ${Vnd.format(total)}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AdminColors.ink),
          ),
          OutlinedButton(
            key: const Key('clear-selection'),
            onPressed: onClear,
            style: OutlinedButton.styleFrom(
              foregroundColor: AdminColors.ink,
              side: const BorderSide(color: AdminColors.kimEdge),
            ),
            child: const Text('Bỏ chọn'),
          ),
        ],
      ),
    );
  }
}
