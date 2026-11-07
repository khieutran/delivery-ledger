import 'package:flutter/material.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/order_models.dart';
import 'order_labels.dart';

const _tableWidth = 900.0;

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
  });

  final List<OrderSummary> orders;
  final Set<String> selected;
  final bool allSelected;
  final ValueChanged<String> onToggle;
  final VoidCallback onToggleAll;
  final ValueChanged<OrderSummary> onOpen;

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
                  _Head('Trạng thái', flex: 2, end: true),
                ] else
                  const Text('Chọn tất cả', style: TextStyle(color: AppPalette.muted)),
              ],
            ),
            const Divider(height: 1),
            for (final order in orders)
              InkWell(
                onTap: () => onOpen(order),
                child: Container(
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: Color(0xFFE3ECF4))),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 6),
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
              ),
          ],
        );
      },
    );
  }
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
        text,
        textAlign: end ? TextAlign.end : TextAlign.start,
        style: const TextStyle(color: AppPalette.muted, fontSize: 13, fontWeight: FontWeight.w600),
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
        style: TextStyle(fontSize: 15, color: AppPalette.ink, fontWeight: strong ? FontWeight.w600 : FontWeight.w400),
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
        _Cell(order.customerName, flex: 3, strong: true),
        _Cell(order.district, flex: 2),
        _Cell(order.packageName, flex: 3),
        _Cell(orderWhen(order), flex: 3),
        _Cell(Vnd.format(order.priceVnd), flex: 2, end: true, strong: true),
        _Cell(Vnd.format(order.depositVnd), flex: 2, end: true),
        Expanded(
          flex: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: OrderStatusChip(status: order.status),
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
            ],
          ),
          Text('${order.code} · ${order.district}', style: const TextStyle(color: AppPalette.muted)),
          Text('${orderWhen(order)} · ${order.packageName}'),
          Text(Vnd.format(order.priceVnd), style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
