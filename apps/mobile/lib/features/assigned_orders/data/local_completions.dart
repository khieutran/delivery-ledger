/// Bản hoàn thành đơn đã bấm trên máy mà chưa gửi xong (tính năng `completion`, Phase 6).
/// Màn Giao Hàng dùng để thẻ đổi sang Hoàn thành ngay, kèm "Chưa đồng bộ".
abstract interface class LocalCompletions {
  /// Trạng thái sau khi tính cả bản hoàn thành chờ gửi.
  String statusOf(String orderId, String status);

  bool isUnsynced(String orderId);

  /// Giờ bấm Xác nhận hoàn thành trên máy.
  DateTime? completedAt(String orderId);

  /// Đã đủ ba ảnh bắt buộc trong bản nháp (nút chính đổi thành Hoàn thành đơn).
  bool reportReady(String orderId);
}
