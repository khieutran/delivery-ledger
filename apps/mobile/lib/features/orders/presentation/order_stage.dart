import '../../../app/app_theme.dart';
import '../../../data/models/order_model.dart';

/// Trạng thái hiển thị của đơn. Dữ liệu cũ có thể ghi `completed` hoặc `in_progress`.
enum OrderStage {
  pending('Chờ Giao', OrderStatusStyle.pending),
  shipping('Đang Giao', OrderStatusStyle.shipping),
  done('Đã Giao', OrderStatusStyle.done),
  cancelled('Đã Hủy', OrderStatusStyle.cancelled);

  const OrderStage(this.label, this.style);

  final String label;
  final OrderStatusStyle style;

  static OrderStage of(OrderModel order) {
    final status = order.status.toLowerCase();
    if (status == OrderModel.statusCancelled) return cancelled;
    if (status.contains('delivered') || status.contains('completed')) return done;
    if (status.contains('confirmed') || status.contains('progress')) return shipping;
    return pending;
  }

  /// Đơn đã giao hoặc đã hủy thì khóa, để số tiền không bị đổi.
  bool get isOpen => this == pending || this == shipping;
}
