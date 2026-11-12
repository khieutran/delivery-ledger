import 'package:flutter/material.dart';

import '../../../../app/admin_theme.dart';
import '../../data/order_models.dart';
import 'order_labels.dart';

/// Lịch sử đơn, mới nhất trước: ai chia cho ai, các lần liên hệ khách.
class OrderHistory extends StatelessWidget {
  const OrderHistory({super.key, required this.events});

  final List<OrderEvent> events;

  static String describe(OrderEvent event) {
    final actor = event.actor.fullName;
    final phone = event.phone ?? '';
    return switch (event.type) {
      'ASSIGNED' => '$actor chia cho ${event.to?.fullName ?? ''}',
      'REASSIGNED' => '$actor chuyển từ ${event.from?.fullName ?? ''} sang ${event.to?.fullName ?? ''}',
      'UNASSIGNED' => '$actor bỏ chia khỏi ${event.from?.fullName ?? ''}',
      'REJECTED' => '$actor từ chối đơn, trả về quản lý',
      'CANCELLED' => '$actor hủy đơn',
      'DETAILS_CHANGED' => '$actor đổi ngày giờ hoặc địa chỉ',
      'CONTACT_SUCCEEDED' => '$actor đã gọi được $phone',
      'CONTACT_FAILED' => '$actor chưa gọi được $phone',
      'RUN_STARTED' => '$actor xuất phát',
      'RUN_CANCELLED' => '$actor hủy xuất phát',
      'ARRIVED' => '$actor tới nơi',
      'KM_EDITED' => '$actor sửa km',
      'COMPLETED' => '$actor hoàn thành đơn',
      'WAGE_CHANGED' => '$actor · công giao được tính lại',
      'RECONCILED' => '$actor đối soát đơn',
      _ => actor,
    };
  }

  /// Giờ nghiệp vụ là giờ Việt Nam (UTC+7), không theo múi giờ của máy đang mở trang.
  static String _when(DateTime time) {
    final local = time.toUtc().add(const Duration(hours: 7));
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${formatDay(local)} $hour:$minute';
  }

  static Color _color(String type) => switch (type) {
    'CONTACT_SUCCEEDED' || 'ARRIVED' || 'COMPLETED' || 'RECONCILED' => const Color(0xFF1F6B4F),
    'CONTACT_FAILED' || 'CANCELLED' || 'REJECTED' => AdminColors.son,
    _ => AdminColors.lam,
  };

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return const Text('Chưa có thay đổi nào.', style: TextStyle(color: AdminColors.muted));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final event in events)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AdminColors.line)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6, right: 12),
                  child: Icon(Icons.circle, size: 9, color: _color(event.type)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        describe(event),
                        style: const TextStyle(fontWeight: FontWeight.w600, color: AdminColors.ink),
                      ),
                      if (event.note.isNotEmpty) Text(event.note, style: const TextStyle(color: AdminColors.ink)),
                      Text(_when(event.recordedAt), style: const TextStyle(fontSize: 12.5, color: AdminColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
