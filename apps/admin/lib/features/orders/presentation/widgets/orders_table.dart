import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/order_models.dart';
import '../../../../app/admin_theme.dart';
import '../../../../shared/widgets/men_lam.dart';
import 'order_labels.dart';
import '../../../../shared/widgets/smooth_wheel.dart';

const _tableWidth = 1000.0;

/// Bảng đơn trên màn rộng, thẻ đơn trên màn hẹp. Mỗi đơn có ô chọn.
class OrdersTable extends StatelessWidget {
  const OrdersTable({
    super.key,
    required this.orders,
    required this.selected,
    required this.allSelected,
    required this.onToggle,
    required this.onToggleAll,
    required this.onOpen,
    this.scrollable = false,
  });

  final List<OrderSummary> orders;
  final Set<String> selected;
  final bool allSelected;
  final ValueChanged<String> onToggle;
  final VoidCallback onToggleAll;
  final ValueChanged<OrderSummary> onOpen;

  /// Bảng nằm trong vùng cao cố định: tiêu đề cột đứng yên, chỉ danh sách cuộn.
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _tableWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Checkbox(
                  key: const Key('select-all'),
                  value: allSelected,
                  onChanged: (_) => onToggleAll(),
                  semanticLabel: 'Chọn tất cả',
                ),
                if (wide) ...const [
                  _Head('Mã', flex: 2),
                  _Head('Khách', flex: 3),
                  _Head('Quận/huyện', flex: 2),
                  _Head('Gói', flex: 3),
                  _Head('Ngày giờ', flex: 3),
                  _Head('Giá', flex: 2, end: true),
                  _Head('Cọc', flex: 2, end: true),
                  _Head('Nhân viên', flex: 3, end: true),
                  _Head('Trạng thái', flex: 2, end: true),
                ] else
                  const Text('Chọn tất cả', style: TextStyle(color: AdminColors.muted)),
              ],
            ),
            const Divider(height: 1, color: AdminColors.lam),
            if (scrollable)
              Expanded(
                // Trang mới thì danh sách mới, cuộn lại từ đầu.
                child: KeyedSubtree(
                  key: ValueKey(orders.isEmpty ? '' : orders.first.id),
                  child: _SmoothList(
                    itemCount: orders.length,
                    itemBuilder: (context, index) => _row(orders[index], wide),
                  ),
                ),
              )
            else
              for (final order in orders) _row(order, wide),
          ],
        );
      },
    );
  }

  Widget _row(OrderSummary order, bool wide) {
    return InkWell(
      onTap: () => onOpen(order),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AdminColors.line)),
        ),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: wide ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            Checkbox(
              key: Key('select-${order.id}'),
              value: selected.contains(order.id),
              onChanged: (_) => onToggle(order.id),
              semanticLabel: 'Chọn ${order.code}',
            ),
            Expanded(
              child: wide ? _WideRow(order: order) : _NarrowRow(order: order),
            ),
          ],
        ),
      ),
    );
  }
}

/// Danh sách đơn cuộn êm bằng bánh xe chuột trên web (đo: mỗi nấc nhảy 100 px trong một khung hình).
class _SmoothList extends StatefulWidget {
  const _SmoothList({required this.itemCount, required this.itemBuilder});

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  State<_SmoothList> createState() => _SmoothListState();
}

class _SmoothListState extends State<_SmoothList> {
  final _controller = SmoothWheelController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView.builder(
    key: const Key('orders-scroll'),
    controller: _controller,
    itemCount: widget.itemCount,
    itemBuilder: widget.itemBuilder,
  );
}

class _Head extends StatelessWidget {
  const _Head(this.text, {required this.flex, this.end = false});

  final String text;
  final int flex;
  final bool end;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        text.toUpperCase(),
        textAlign: end ? TextAlign.end : TextAlign.start,
        style: const TextStyle(
          color: AdminColors.muted,
          fontSize: 11.5,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.text, {required this.flex, this.end = false, this.strong = false});

  final String text;
  final int flex;
  final bool end;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        overflow: TextOverflow.ellipsis,
        textAlign: end ? TextAlign.end : TextAlign.start,
        style: TextStyle(
          fontSize: 15,
          fontFeatures: const [FontFeature.tabularFigures()],
          color: AdminColors.ink,
          fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
    );
  }
}

class _WideRow extends StatelessWidget {
  const _WideRow({required this.order});

  final OrderSummary order;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _Cell(order.code, flex: 2),
        Expanded(
          flex: 3,
          child: _TwoLines(title: order.customerName, detail: order.phones.join(' - ')),
        ),
        _Cell(order.district, flex: 2),
        Expanded(
          flex: 3,
          child: Row(
            children: [
              MamIcon(
                kind: mamKindFor(templateName: order.templateName, packageName: order.packageName),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(order.packageName, overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
        Expanded(
          flex: 3,
          child: _TwoLines(title: orderWhen(order), detail: lunarLabel(order.ceremonyDate), lunar: true),
        ),
        _Cell(Vnd.format(order.priceVnd), flex: 2, end: true, strong: true),
        _Cell(Vnd.format(order.depositVnd), flex: 2, end: true),
        Expanded(flex: 3, child: _Assignee(order: order, end: true)),
        Expanded(
          flex: 2,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              OrderStatusChip(status: order.status),
              if (lateLabel(late: order.late, arrivedLateMinutes: order.arrivedLateMinutes) case final text?) ...[
                const SizedBox(height: 4),
                LateTag(text: text),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
      ],
    );
  }
}

class _NarrowRow extends StatelessWidget {
  const _NarrowRow({required this.order});

  final OrderSummary order;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12, top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(order.customerName, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              OrderStatusChip(status: order.status),
              if (lateLabel(late: order.late, arrivedLateMinutes: order.arrivedLateMinutes) case final text?)
                LateTag(text: text),
            ],
          ),
          Text('${order.code} · ${order.district}', style: const TextStyle(color: AdminColors.muted)),
          Text('${orderWhen(order)} · ${order.packageName}'),
          Text(lunarLabel(order.ceremonyDate), style: const TextStyle(color: AdminColors.lam, fontSize: 12.5)),
          _Assignee(order: order),
          Text(Vnd.format(order.priceVnd), style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _TwoLines extends StatelessWidget {
  const _TwoLines({required this.title, required this.detail, this.lunar = false});

  final String title;
  final String detail;
  final bool lunar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 15, fontWeight: lunar ? FontWeight.w400 : FontWeight.w600, color: AdminColors.ink),
        ),
        Text(
          detail,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12.5, color: lunar ? AdminColors.lam : AdminColors.muted),
        ),
      ],
    );
  }
}

/// Người đang giữ đơn và số lần chưa gọi được khách.
class _Assignee extends StatelessWidget {
  const _Assignee({required this.order, this.end = false});

  final OrderSummary order;
  final bool end;

  @override
  Widget build(BuildContext context) {
    final align = end ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final person = order.assignee;
    final back = order.returned;
    if (back != null && !order.isCancelled) {
      return Column(
        crossAxisAlignment: align,
        children: [
          const Text(
            'Bị trả về',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AdminColors.son),
          ),
          Text(
            '${back.by.fullName}: ${back.reason}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: end ? TextAlign.end : TextAlign.start,
            style: const TextStyle(fontSize: 12.5, color: AdminColors.son),
          ),
        ],
      );
    }
    if (person == null || order.isCancelled) {
      return Column(
        crossAxisAlignment: align,
        children: [
          Text(
            order.isCancelled ? '' : 'Chưa chia',
            style: const TextStyle(color: AdminColors.muted, fontStyle: FontStyle.italic),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(
          person.fullName,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AdminColors.ink),
        ),
        if (order.failedContactCount > 0)
          Text(
            'Chưa gọi được ${order.failedContactCount}',
            style: const TextStyle(fontSize: 12.5, color: AdminColors.son, fontWeight: FontWeight.w600),
          ),
      ],
    );
  }
}
