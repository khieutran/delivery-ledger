import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'courier_order.dart';

/// Hẹn một thông báo trên máy; test thay bằng bản giả.
abstract class ReminderScheduler {
  Future<void> cancelAll();
  Future<void> schedule({required int id, required DateTime at, required String title, required String body});
}

/// Mã thông báo ổn định theo id đơn (FNV-1a 31 bit), để đặt lại không sinh nhắc trùng.
int reminderId(String orderId) {
  var hash = 0x811c9dc5;
  for (final unit in orderId.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

final _time = RegExp(r'^(\d{1,2}):(\d{2})$');

/// Giờ hẹn (giờ Việt Nam) của đơn đổi ra thời điểm UTC; không có giờ thì null.
DateTime? appointmentOf(CourierOrder order) {
  final match = _time.firstMatch(order.ceremonyTime);
  if (match == null) return null;
  final day = order.ceremonyDate;
  return DateTime.utc(day.year, day.month, day.day, int.parse(match.group(1)!) - 7, int.parse(match.group(2)!));
}

/// Nhắc trễ đặt sẵn trên máy: hiện kể cả khi app tắt hoặc mất mạng (FR-011, research R6).
class LateReminders {
  LateReminders(this.scheduler, {DateTime Function()? now}) : _now = now ?? (() => DateTime.now().toUtc());

  final ReminderScheduler scheduler;
  final DateTime Function() _now;

  /// Hủy hết rồi đặt lại cho mọi đơn chưa tới có mốc nhắc ở tương lai.
  /// [statusOf] cho trạng thái đã tính cả thao tác trên máy chưa đồng bộ.
  Future<void> sync(
    List<CourierOrder> orders, {
    required int lateMinutes,
    String Function(String orderId, String serverStatus)? statusOf,
  }) async {
    await scheduler.cancelAll();
    final now = _now();
    for (final order in orders) {
      final status = statusOf?.call(order.id, order.status) ?? order.status;
      if (status == 'ARRIVED' || status == 'COMPLETED' || status == 'CANCELLED') continue;
      final appointment = appointmentOf(order);
      if (appointment == null) continue;
      final at = appointment.subtract(Duration(minutes: lateMinutes));
      if (!at.isAfter(now)) continue;
      await scheduler.schedule(
        id: reminderId(order.id),
        at: at,
        title: 'Còn $lateMinutes phút tới giờ hẹn đơn ${order.code}',
        body: '${status == 'ON_THE_WAY' ? 'Đang trên đường' : 'Chưa xuất phát'}. Có mặt lúc ${order.ceremonyTime}.',
      );
    }
  }
}

/// Bản thật: flutter_local_notifications, múi giờ Việt Nam cố định.
class LocalNotificationScheduler implements ReminderScheduler {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _exact = false;
  bool _ready = false;

  static const _channel = AndroidNotificationDetails(
    'late_reminders',
    'Nhắc trễ giờ hẹn',
    channelDescription: 'Nhắc khi sắp tới giờ hẹn mà chưa tới nơi',
    importance: Importance.high,
    priority: Priority.high,
    icon: 'ic_notification',
  );

  /// Khởi tạo và xin quyền thông báo. Không tự mở trang Cài đặt xin báo thức chính xác
  /// (nhân viên không hiểu vì sao bị đẩy sang đó): máy đã cho thì nhắc đúng phút, chưa cho
  /// thì Android nhắc gần đúng, có thể trễ vài phút.
  Future<void> init() async {
    if (_ready) return;
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_notification')),
    );
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    _exact = await android?.canScheduleExactNotifications() ?? false;
    _ready = true;
  }

  @override
  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }

  @override
  Future<void> schedule({required int id, required DateTime at, required String title, required String body}) async {
    await init();
    await _plugin.zonedSchedule(
      id: id,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: const NotificationDetails(android: _channel),
      androidScheduleMode: _exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle,
      title: title,
      body: body,
    );
  }
}
