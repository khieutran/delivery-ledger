import 'courier_order.dart';
import 'late_reminders.dart';

enum LateKind { none, soon, late }

/// Mức cảnh báo trễ của một đơn: gần trễ kèm số phút còn lại, hoặc trễ kèm số phút đã trễ.
class LateLevel {
  const LateLevel(this.kind, [this.minutes = 0]);
  static const none = LateLevel(LateKind.none);

  final LateKind kind;
  final int minutes;

  @override
  bool operator ==(Object other) => other is LateLevel && other.kind == kind && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(kind, minutes);

  @override
  String toString() => 'LateLevel($kind, $minutes)';
}

const _watched = {'ASSIGNED', 'CONTACTED', 'ON_THE_WAY'};

/// Cảnh báo trễ tính trên máy để tự đổi theo giờ (research R3). [status] là trạng thái đã tính cả
/// thao tác chạy đơn chưa gửi; [lateMinutes] là ngưỡng cảnh báo trễ của công ty.
LateLevel lateLevel(CourierOrder order, {required String status, required DateTime now, required int lateMinutes}) {
  if (!_watched.contains(status)) return LateLevel.none;
  final appointment = appointmentOf(order);
  if (appointment == null) return LateLevel.none;
  final seconds = appointment.difference(now.toUtc()).inSeconds;
  if (seconds <= 0) {
    final late = -seconds ~/ 60;
    return LateLevel(LateKind.late, late < 1 ? 1 : late);
  }
  if (seconds > lateMinutes * 60) return LateLevel.none;
  return LateLevel(LateKind.soon, (seconds + 59) ~/ 60);
}
