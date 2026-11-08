import 'package:flutter/material.dart';

import '../../data/courier_order.dart';
import '../../data/contact_queue.dart';
import 'order_status_badge.dart';

class AssignedOrderCard extends StatelessWidget {
  const AssignedOrderCard({
    super.key,
    required this.order,
    required this.onTap,
    this.pending = false,
    this.pendingContacts = const [],
  });
  final CourierOrder order;
  final VoidCallback onTap;
  final bool pending;
  final List<PendingContact> pendingContacts;
  @override
  Widget build(BuildContext context) {
    final failures = order.failedContactCount + pendingContacts.where((item) => item.result == 'NOT_REACHED').length;
    final status = pendingContacts.any((item) => item.result == 'REACHED') ? 'CONTACTED' : order.status;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${order.code} · ${order.customerName}', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('${order.ceremonyTime} · ${order.district}', softWrap: true),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OrderStatusBadge(status: status),
                  if (failures > 0) Text('$failures lần chưa gọi được'),
                  if (pending) const Text('Chưa đồng bộ'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
