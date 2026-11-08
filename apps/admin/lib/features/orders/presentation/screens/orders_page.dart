import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../data/assignment_repository.dart';
import '../../data/order_models.dart';
import '../../data/orders_repository.dart';
import '../controllers/orders_controller.dart';
import '../widgets/assign_dialog.dart';
import '../widgets/orders_filter_bar.dart';
import '../widgets/orders_table.dart';

/// Danh sách đơn: lọc theo quận/huyện, ngày, trạng thái; chọn nhiều đơn.
class OrdersPage extends StatefulWidget {
  const OrdersPage({
    super.key,
    required this.repository,
    required this.assignment,
    required this.onImport,
    required this.onCreate,
    required this.onOpen,
    this.controller,
  });

  final OrdersRepository repository;
  final AssignmentRepository assignment;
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

  /// Nhân viên cho bộ lọc theo người nhận.
  List<Assignee> _people = const [];

  @override
  void initState() {
    super.initState();
    _controller.load();
    _loadPeople();
  }

  Future<void> _loadPeople() async {
    try {
      final people = await widget.assignment.assignees(const []);
      if (mounted) setState(() => _people = people);
    } on Exception {
      // Bộ lọc nhân viên chỉ là phụ; lỗi tải danh sách không chặn màn đơn.
    }
  }

  void _say(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _assignSelected() async {
    final result = await showAssignDialog(context, repository: widget.assignment, orders: _controller.selectedOrders);
    if (result == null || !mounted) return;
    final cancelled = result.skipped.where((skip) => skip.reason == 'CANCELLED').length;
    final parts = [
      'Đã chia ${result.assigned.length} đơn',
      if (result.unchanged.isNotEmpty) '${result.unchanged.length} đơn đã thuộc người này',
      if (cancelled > 0) 'bỏ qua $cancelled đơn đã hủy',
    ];
    _controller.clearSelection();
    await _controller.load();
    await _loadPeople();
    if (mounted) _say(parts.join(', '));
  }

  Future<void> _unassignSelected() async {
    final held = [
      for (final order in _controller.selectedOrders)
        if (order.isHeld) order.id,
    ];
    try {
      final result = await widget.assignment.unassign(held);
      _controller.clearSelection();
      await _controller.load();
      if (mounted) _say('Đã bỏ chia ${result.unassigned.length} đơn');
    } on Exception catch (error) {
      if (mounted) _say(errorMessage(error));
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  Widget _body({required bool scrollable}) {
    final page = _controller.page;
    if (page == null || _controller.error != null) {
      return SizedBox(
        height: 280,
        child: LoadView(error: _controller.error, onRetry: _controller.load),
      );
    }
    if (page.items.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(
          child: Text('Chưa có đơn nào', style: TextStyle(fontSize: 16, color: AdminColors.muted)),
        ),
      );
    }
    return OrdersTable(
      orders: _controller.visibleItems,
      selected: _controller.selected,
      allSelected: _controller.allSelected,
      onToggle: _controller.toggleSelected,
      onToggleAll: _controller.toggleAll,
      onOpen: widget.onOpen,
      scrollable: scrollable,
    );
  }

  Widget _toolbar() {
    return OrdersFilterBar(
      controller: _controller,
      assignees: _people,
      leading: Text('Đơn hàng', maxLines: 1, style: PageHeader.titleStyle),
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
    );
  }

  Widget _panel({required bool fixed}) {
    final table = _body(scrollable: fixed);
    return AdminPanel(
      child: Column(
        mainAxisSize: fixed ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 2, child: _controller.loading ? const LinearProgressIndicator(minHeight: 2) : null),
          if (fixed) Expanded(child: table) else table,
          _Pager(
            total: _controller.page?.items.length ?? 0,
            pageIndex: _controller.pageIndex,
            pageCount: _controller.pageCount,
            onPage: _controller.goToPage,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final selected = _controller.selected.length;
        return LayoutBuilder(
          builder: (context, box) {
            // Màn đủ lớn: trang đứng yên, chỉ danh sách trong bảng cuộn.
            // Màn nhỏ: cả trang cuộn để thanh lọc không chiếm hết chỗ.
            final fixed = box.maxWidth >= 700 && box.maxHeight >= 560;
            const toolbarPadding = PageHeader.padding;
            const panelPadding = EdgeInsets.symmetric(horizontal: 24);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (fixed) ...[
                  Padding(padding: toolbarPadding, child: _toolbar()),
                  Expanded(
                    child: Padding(padding: panelPadding, child: _panel(fixed: true)),
                  ),
                  if (selected == 0) const SizedBox(height: 20),
                ] else
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 24),
                      children: [
                        Padding(padding: toolbarPadding, child: _toolbar()),
                        Padding(padding: panelPadding, child: _panel(fixed: false)),
                      ],
                    ),
                  ),
                if (selected > 0)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 12, 28, 16),
                      child: _SelectionBar(
                        count: selected,
                        total: _controller.selectedTotal,
                        onClear: _controller.clearSelection,
                        onAssign: _assignSelected,
                        onUnassign: _controller.selectedOrders.any((order) => order.isHeld) ? _unassignSelected : null,
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

/// Số đơn và chuyển trang, nằm cuối bảng.
class _Pager extends StatelessWidget {
  const _Pager({required this.total, required this.pageIndex, required this.pageCount, required this.onPage});

  final int total;
  final int pageIndex;
  final int pageCount;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final first = total == 0 ? 0 : pageIndex * OrdersController.pageSize + 1;
    final last = ((pageIndex + 1) * OrdersController.pageSize).clamp(0, total);
    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AdminColors.lam)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 4,
        children: [
          Wrap(
            spacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '$total đơn',
                style: const TextStyle(fontWeight: FontWeight.w700, color: AdminColors.ink),
              ),
              if (total > 0) Text('Đang xem $first–$last', style: const TextStyle(color: AdminColors.muted)),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: const Key('page-prev'),
                  tooltip: 'Trang trước',
                  onPressed: pageIndex > 0 ? () => onPage(pageIndex - 1) : null,
                  icon: const Icon(Icons.chevron_left),
                ),
                Text('Trang ${pageIndex + 1}/$pageCount', style: brandSerif(fontSize: 20, color: AdminColors.lamDeep)),
                IconButton(
                  key: const Key('page-next'),
                  tooltip: 'Trang sau',
                  onPressed: pageIndex < pageCount - 1 ? () => onPage(pageIndex + 1) : null,
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Thanh đơn đang chọn màu vàng thếp, tách hẳn khỏi tông xanh của thanh bên.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({
    required this.count,
    required this.total,
    required this.onClear,
    required this.onAssign,
    required this.onUnassign,
  });

  final int count;
  final int total;
  final VoidCallback onClear;
  final VoidCallback onAssign;

  /// Null khi không đơn nào đang chọn có người giữ.
  final VoidCallback? onUnassign;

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
          FilledButton.icon(
            key: const Key('assign-selected'),
            onPressed: onAssign,
            icon: const Icon(Icons.assignment_ind_outlined),
            label: const Text('Chia cho nhân viên'),
          ),
          OutlinedButton(
            key: const Key('unassign-selected'),
            onPressed: onUnassign,
            style: OutlinedButton.styleFrom(
              foregroundColor: AdminColors.ink,
              side: const BorderSide(color: AdminColors.kimEdge),
            ),
            child: const Text('Bỏ chia'),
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
