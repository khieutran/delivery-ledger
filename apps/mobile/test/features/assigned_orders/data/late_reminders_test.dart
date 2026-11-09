import 'package:flutter_test/flutter_test.dart';
import 'package:so_giao_hang/features/assigned_orders/data/courier_order.dart';
import 'package:so_giao_hang/features/assigned_orders/data/late_reminders.dart';

class FakeScheduler implements ReminderScheduler {
  final scheduled = <int, ({DateTime at, String title, String body})>{};
  int cancels = 0;

  @override
  Future<void> cancelAll() async {
    cancels++;
    scheduled.clear();
  }

  @override
  Future<void> schedule({required int id, required DateTime at, required String title, required String body}) async {
    scheduled[id] = (at: at, title: title, body: body);
  }
}

CourierOrder order(String id, {String date = '2026-11-12', String time = '10:00', String status = 'CONTACTED'}) =>
    CourierOrder.fromJson({'id': id, 'code': 'DH$id', 'status': status, 'ceremonyDate': date, 'ceremonyTime': time});

void main() {
  // 07:00 giờ Việt Nam ngày 12/11.
  final now = DateTime.utc(2026, 11, 12, 0);
  late FakeScheduler scheduler;
  late LateReminders reminders;

  setUp(() {
    scheduler = FakeScheduler();
    reminders = LateReminders(scheduler, now: () => now);
  });

  test('đặt nhắc đúng mốc giờ hẹn trừ ngưỡng, theo giờ Việt Nam', () async {
    await reminders.sync([order('1', time: '10:00')], lateMinutes: 30);
    final reminder = scheduler.scheduled.values.single;
    // 10:00 giờ Việt Nam trừ 30 phút là 02:30 giờ UTC.
    expect(reminder.at, DateTime.utc(2026, 11, 12, 2, 30));
    expect(reminder.title, 'Còn 30 phút tới giờ hẹn đơn DH1');
    expect(reminder.body, 'Chưa xuất phát. Có mặt lúc 10:00.');
  });

  test('ghi rõ đang trên đường khi đơn đã xuất phát', () async {
    await reminders.sync([order('1', status: 'ON_THE_WAY')], lateMinutes: 30);
    expect(scheduler.scheduled.values.single.body, 'Đang trên đường. Có mặt lúc 10:00.');
  });

  test('không đặt cho đơn đã tới, không có giờ, mốc đã qua; đơn chưa liên hệ vẫn đặt', () async {
    await reminders.sync([
      order('1', status: 'ARRIVED'),
      order('2', time: ''),
      order('3', time: '07:20'),
      order('4', status: 'ASSIGNED', time: '11:00'),
    ], lateMinutes: 30);
    expect(scheduler.scheduled.keys, [reminderId('4')]);
  });

  test('tải lại thì hủy nhắc cũ và đặt lại theo ngưỡng mới', () async {
    await reminders.sync([order('1')], lateMinutes: 30);
    await reminders.sync([order('1')], lateMinutes: 60);
    expect(scheduler.cancels, 2);
    expect(scheduler.scheduled.values.single.at, DateTime.utc(2026, 11, 12, 2));
    expect(scheduler.scheduled.values.single.title, 'Còn 60 phút tới giờ hẹn đơn DH1');
  });

  test('trạng thái trên máy (chưa đồng bộ) được tính trước trạng thái máy chủ', () async {
    await reminders.sync(
      [order('1'), order('2')],
      lateMinutes: 30,
      statusOf: (id, server) => id == '1' ? 'ARRIVED' : server,
    );
    expect(scheduler.scheduled.keys, [reminderId('2')]);
  });
}
