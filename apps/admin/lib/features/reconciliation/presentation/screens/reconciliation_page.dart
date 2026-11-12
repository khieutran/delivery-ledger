import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/admin_panel.dart';
import '../../../../shared/widgets/men_lam.dart';
import '../../../orders/presentation/widgets/order_labels.dart' show formatDay;
import '../../data/reconciliation_models.dart';
import '../../data/reconciliation_repository.dart';
import '../controllers/reconciliation_controller.dart';
import '../widgets/create_ticket_dialog.dart';
import '../widgets/recon_format.dart';

/// Đối soát (specs/011 US4): đơn chờ đối soát để tick và tạo phiếu, danh sách phiếu, ca đã chốt.
class ReconciliationPage extends StatelessWidget {
  const ReconciliationPage({super.key, required this.repository});

  final ReconciliationRepository repository;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            title: 'Đối soát',
            subtitle: 'Tick các đơn nhân viên đã nộp tiền rồi tạo một phiếu đối soát',
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: AdminColors.lamDeep,
              indicatorColor: AdminColors.lam,
              tabs: [
                Tab(text: 'Chờ đối soát'),
                Tab(text: 'Phiếu đối soát'),
                Tab(text: 'Ca làm'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                _OpenOrdersTab(repository: repository),
                _TicketsTab(repository: repository),
                _ShiftsTab(repository: repository),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OpenOrdersTab extends StatefulWidget {
  const _OpenOrdersTab({required this.repository});

  final ReconciliationRepository repository;

  @override
  State<_OpenOrdersTab> createState() => _OpenOrdersTabState();
}

class _OpenOrdersTabState extends State<_OpenOrdersTab> with AutomaticKeepAliveClientMixin {
  late final _controller = ReconciliationController(widget.repository)..start();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickDays() async {
    final filter = _controller.filter;
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: filter.from == null ? null : DateTimeRange(start: filter.from!, end: filter.to ?? filter.from!),
      helpText: 'Chọn khoảng ngày giao',
    );
    if (range == null) return;
    await _controller.setFilter(ReconFilter(courierId: filter.courierId, from: range.start, to: range.end));
  }

  Future<void> _create() async {
    final preview = _controller.preview;
    if (preview == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final ticket = await showDialog<ReconTicket>(
      context: context,
      builder: (_) => CreateTicketDialog(
        preview: preview,
        onSave: (receivedVnd, note) => _controller.create(id: newTicketId(), receivedVnd: receivedVnd, note: note),
      ),
    );
    if (ticket != null) messenger.showSnackBar(SnackBar(content: Text('Đã tạo phiếu đối soát số ${ticket.number}')));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final controller = _controller;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                children: [
                  _filters(controller),
                  const SizedBox(height: 14),
                  DoubleRuleFrame(padding: const EdgeInsets.fromLTRB(8, 8, 8, 8), child: _rows(controller)),
                ],
              ),
            ),
            _SummaryBar(
              preview: controller.preview,
              count: controller.selected.length,
              onCreate: controller.selected.isEmpty || controller.preview == null ? null : _create,
            ),
          ],
        );
      },
    );
  }

  Widget _filters(ReconciliationController controller) {
    final filter = controller.filter;
    final days = filter.from == null
        ? 'Mọi ngày giao'
        : '${formatDay(filter.from!)} – ${formatDay(filter.to ?? filter.from!)}';
    return Wrap(
      spacing: 12,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 260,
          child: DropdownButtonFormField<String?>(
            key: const Key('recon-courier'),
            initialValue: filter.courierId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Nhân viên'),
            items: [
              const DropdownMenuItem<String?>(value: null, child: Text('Tất cả nhân viên')),
              for (final courier in controller.couriers)
                DropdownMenuItem<String?>(
                  value: courier.id,
                  child: Text(courier.fullName, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) => controller.setFilter(ReconFilter(courierId: value, from: filter.from, to: filter.to)),
          ),
        ),
        OutlinedButton.icon(
          key: const Key('recon-days'),
          onPressed: _pickDays,
          icon: const Icon(Icons.date_range_outlined),
          label: Text(days),
        ),
        if (filter.from != null)
          TextButton(
            onPressed: () => controller.setFilter(ReconFilter(courierId: filter.courierId)),
            child: const Text('Bỏ lọc ngày'),
          ),
      ],
    );
  }

  Widget _rows(ReconciliationController controller) {
    if (controller.loading && controller.orders.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (controller.error != null && controller.orders.isEmpty) {
      return LoadView(error: controller.error, onRetry: controller.load);
    }
    if (controller.orders.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text('Không còn đơn hoàn thành nào chờ đối soát', style: TextStyle(color: AdminColors.muted)),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CheckboxListTile(
          key: const Key('recon-check-all'),
          value: controller.allSelected,
          onChanged: (_) => controller.toggleAll(),
          controlAffinity: ListTileControlAffinity.leading,
          title: Text('Chọn tất cả ${controller.orders.length} đơn theo bộ lọc'),
        ),
        const Divider(height: 1),
        for (final order in controller.orders)
          _OrderRow(
            order: order,
            checked: controller.selected.contains(order.id),
            onTap: () => controller.toggle(order.id),
          ),
      ],
    );
  }
}

class _OrderRow extends StatelessWidget {
  const _OrderRow({required this.order, required this.checked, required this.onTap});

  final ReconOrder order;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(key: Key('recon-check-${order.id}'), value: checked, onChanged: (_) => onTap()),
            const SizedBox(width: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      Text(
                        order.code,
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AdminColors.lamDeep),
                      ),
                      Text(order.customerName, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${order.courier?.fullName ?? 'Chưa rõ nhân viên'} · giao ${formatDay(order.ceremonyDate)}',
                    style: const TextStyle(fontSize: 13, color: AdminColors.muted),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(methodLabel(order.method)),
                      _Pair(label: 'Tiền mặt', value: order.cashVnd),
                      _Pair(label: 'Công', value: order.wageVnd),
                      if (order.shiftId == null) const _Tag(text: 'Nhân viên chưa chốt ca'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Nhãn và số tiền đặt cạnh nhau; số tiền là một chữ riêng để dễ đọc và dễ tìm.
class _Pair extends StatelessWidget {
  const _Pair({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$label ', style: const TextStyle(color: AdminColors.muted)),
      Text(Vnd.format(value), style: const TextStyle(fontWeight: FontWeight.w600)),
    ],
  );
}

class _Tag extends StatelessWidget {
  const _Tag({super.key, required this.text, this.color = AdminColors.son});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      border: Border.all(color: color),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 12, color: color, fontWeight: FontWeight.w600),
    ),
  );
}

/// Thanh dưới: tổng của các đơn đã tick (do máy chủ cộng) và nút tạo phiếu.
class _SummaryBar extends StatelessWidget {
  const _SummaryBar({required this.preview, required this.count, required this.onCreate});

  final ReconPreview? preview;
  final int count;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final preview = this.preview;
    return Material(
      color: AdminColors.menPaper,
      elevation: 6,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
          child: Wrap(
            spacing: 24,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (preview == null)
                Text(
                  count == 0 ? 'Tick các đơn để xem tổng' : 'Đang cộng tổng…',
                  style: const TextStyle(color: AdminColors.muted),
                )
              else
                Wrap(
                  key: const Key('recon-summary'),
                  spacing: 24,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SummaryFigure(
                      label: '${preview.orderCount} đơn · Tiền mặt đã nhận',
                      value: Vnd.format(preview.cashVnd),
                    ),
                    SummaryFigure(
                      label: 'Chuyển khoản',
                      value: '${preview.transferCount} đơn · ${Vnd.format(preview.transferVnd)}',
                    ),
                    SummaryFigure(label: 'Tiền công', value: Vnd.format(preview.wageVnd)),
                    SummaryFigure(
                      label: dueLabel(preview.dueVnd),
                      value: Vnd.format(preview.dueVnd.abs()),
                      strong: true,
                    ),
                    if (preview.unshiftedCount > 0) _Tag(text: '${preview.unshiftedCount} đơn nhân viên chưa chốt ca'),
                  ],
                ),
              FilledButton.icon(
                key: const Key('recon-create'),
                onPressed: onCreate,
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Tạo phiếu đối soát'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketsTab extends StatefulWidget {
  const _TicketsTab({required this.repository});

  final ReconciliationRepository repository;

  @override
  State<_TicketsTab> createState() => _TicketsTabState();
}

class _TicketsTabState extends State<_TicketsTab> {
  late Future<List<ReconTicket>> _tickets = widget.repository.tickets();

  void _reload() => setState(() => _tickets = widget.repository.tickets());

  Future<void> _open(ReconTicket ticket) => showDialog<void>(
    context: context,
    builder: (_) => _TicketDialog(load: widget.repository.ticket(ticket.id)),
  );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ReconTicket>>(
      future: _tickets,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return LoadView(error: errorMessage(snapshot.error!), onRetry: _reload);
        final tickets = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            DoubleRuleFrame(
              padding: const EdgeInsets.all(8),
              child: tickets.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Chưa có phiếu đối soát nào', style: TextStyle(color: AdminColors.muted)),
                    )
                  : Column(
                      children: [
                        for (final ticket in tickets)
                          ListTile(
                            key: Key('recon-ticket-${ticket.id}'),
                            onTap: () => _open(ticket),
                            title: Text(
                              'Phiếu số ${ticket.number}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              '${ticket.createdBy.fullName} · ${vnTime(ticket.createdAt)} · ${ticket.orderCount} đơn',
                            ),
                            trailing: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  dueLabel(ticket.dueVnd),
                                  style: const TextStyle(fontSize: 12, color: AdminColors.muted),
                                ),
                                Text(
                                  Vnd.format(ticket.dueVnd.abs()),
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _TicketDialog extends StatelessWidget {
  const _TicketDialog({required this.load});

  final Future<ReconTicket> load;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: SizedBox(
        width: 560,
        child: FutureBuilder<ReconTicket>(
          future: load,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Text(errorMessage(snapshot.error!));
            final ticket = snapshot.data;
            if (ticket == null) return const SizedBox(height: 120, child: Center(child: CircularProgressIndicator()));
            Widget row(String label, String value) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(label, style: const TextStyle(color: AdminColors.muted)),
                  ),
                  Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            );
            return SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Phiếu số ${ticket.number}', style: brandSerif(fontSize: 30, color: AdminColors.lamDeep)),
                  Text(
                    '${ticket.createdBy.fullName} tạo lúc ${vnTime(ticket.createdAt)}',
                    style: const TextStyle(color: AdminColors.muted),
                  ),
                  const SizedBox(height: 12),
                  row('Số đơn', '${ticket.orderCount}'),
                  row('Tiền mặt đã nhận', Vnd.format(ticket.cashVnd)),
                  row('Chuyển khoản', '${ticket.transferCount} đơn · ${Vnd.format(ticket.transferVnd)}'),
                  row('Tiền công', Vnd.format(ticket.wageVnd)),
                  row(dueLabel(ticket.dueVnd), Vnd.format(ticket.dueVnd.abs())),
                  row(
                    ticket.receivedVnd < 0 ? 'Công ty đã trả' : 'Tiền mặt thực nhận',
                    Vnd.format(ticket.receivedVnd.abs()),
                  ),
                  if (ticket.note.isNotEmpty) row('Ghi chú', ticket.note),
                  const Divider(height: 24),
                  for (final order in ticket.orders)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(order.customerName),
                      subtitle: Text('${order.code} · ${order.courier?.fullName ?? ''} · ${methodLabel(order.method)}'),
                      trailing: Text('Công ${Vnd.format(order.wageVnd)}'),
                    ),
                ],
              ),
            );
          },
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Đóng'))],
    );
  }
}

class _ShiftsTab extends StatefulWidget {
  const _ShiftsTab({required this.repository});

  final ReconciliationRepository repository;

  @override
  State<_ShiftsTab> createState() => _ShiftsTabState();
}

class _ShiftsTabState extends State<_ShiftsTab> {
  late Future<List<ShiftRow>> _shifts = widget.repository.shifts(const ReconFilter());

  void _reload() => setState(() => _shifts = widget.repository.shifts(const ReconFilter()));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ShiftRow>>(
      future: _shifts,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return LoadView(error: errorMessage(snapshot.error!), onRetry: _reload);
        final shifts = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          children: [
            DoubleRuleFrame(
              padding: const EdgeInsets.all(8),
              child: shifts.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Chưa có ca nào được chốt', style: TextStyle(color: AdminColors.muted)),
                    )
                  : Column(
                      children: [
                        for (final shift in shifts)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Wrap(
                              spacing: 20,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(shift.courier.fullName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text('Chốt ${vnTime(shift.closedAt)} · ${shift.orderCount} đơn'),
                                _Pair(label: 'Tiền mặt', value: shift.cashVnd),
                                _Pair(label: 'Công', value: shift.wageVnd),
                                _Pair(label: dueLabel(shift.dueVnd), value: shift.dueVnd.abs()),
                                _Tag(
                                  key: Key('shift-state-${shift.id}'),
                                  text: shift.reconciled ? 'Đã đối soát' : 'Chờ đối soát',
                                  color: shift.reconciled ? AdminColors.lam : AdminColors.kimEdge,
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}
