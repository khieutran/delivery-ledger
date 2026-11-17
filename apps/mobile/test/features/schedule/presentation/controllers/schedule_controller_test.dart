import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/schedule/data/schedule_cache.dart';
import 'package:so_giao_hang/features/schedule/data/schedule_repository.dart';
import 'package:so_giao_hang/features/schedule/presentation/controllers/schedule_controller.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

import '../../data/schedule_models_test.dart' show weekJson;

/// Máy chủ giả của lịch: trả JSON thật, ghi lại thân các lần gửi.
class ScheduleApi implements ApiClient {
  @override
  void Function()? onUnauthorized;
  bool offline = false;
  Map<String, Map<String, dynamic>> weeks = {
    '2026-11-16': weekJson(),
    '2026-11-09': weekJson(weekStart: '2026-11-09', lockedDays: 7),
  };
  final puts = <Map<String, dynamic>>[];
  ApiException? putError;

  @override
  Future<dynamic> request(String method, String path, {String? token, Object? body}) async {
    if (offline) throw const ConnectionException();
    if (method == 'GET' && path.startsWith('/me/schedule')) {
      final week = Uri.parse(path).queryParameters['week'] ?? '2026-11-16';
      return weeks[week];
    }
    if (method == 'PUT' && path == '/me/schedule') {
      final sent = Map<String, dynamic>.from(body! as Map);
      puts.add(sent);
      if (putError != null) throw putError!;
      final next = Map<String, dynamic>.from(weeks[sent['weekStart']]!);
      next['days'] = [
        for (final (index, day) in (sent['days'] as List).indexed)
          {...(next['days'] as List)[index] as Map<String, dynamic>, ...day as Map<String, dynamic>},
      ];
      next['submittedAt'] = '2026-11-15T02:10:00.000Z';
      next['version'] = '2026-11-15T02:10:00.000Z';
      return weeks[sent['weekStart'] as String] = next;
    }
    throw StateError('route lạ $method $path');
  }
}

void main() {
  late Box<dynamic> box;
  late ScheduleApi api;
  late ScheduleController controller;

  setUp(() async {
    box = await Hive.openBox<dynamic>('schedule_controller_test', bytes: Uint8List(0));
    api = ScheduleApi();
    controller = ScheduleController(
      repository: ScheduleRepository(api: api, token: () => 't'),
      cache: ScheduleCache(box, now: () => DateTime.utc(2026, 11, 15, 2, 5)),
      // Chủ nhật 15/11 09:00 giờ Việt Nam: tuần sau chưa ngày nào tới giờ khóa.
      now: () => DateTime.utc(2026, 11, 15, 2),
    );
  });
  tearDown(() async {
    controller.dispose();
    await box.close();
  });

  test('mở mặc định tuần sau; tuần này là 7 ngày trước đó', () async {
    await controller.load();
    expect(controller.week!.weekStart, '2026-11-16');
    expect(controller.thisWeekStart, '2026-11-09');
    expect(controller.nextWeekStart, '2026-11-16');
    await controller.select(controller.thisWeekStart!);
    expect(controller.week!.weekStart, '2026-11-09');
  });

  test('đổi ca, ghi chú rồi gửi kèm baseVersion; chặn ngày khóa và ca có đơn mà không gọi máy chủ', () async {
    api.weeks['2026-11-16'] = weekJson(lockedDays: 1);
    await controller.load();
    expect(controller.toggle('2026-11-16', Shift.morning), 'Ngày này đã khóa. Muốn đổi, báo quản lý.');
    expect(controller.toggle('2026-11-18', Shift.afternoon), 'Đã có đơn DH000160 ca này. Báo quản lý để chia lại.');
    expect(controller.toggle('2026-11-19', Shift.morning), isNull);
    controller.setNote('2026-11-19', 'Về trước 17:00');
    expect(controller.dirty, isTrue);
    expect(await controller.send(), 'Đã gửi lịch, có hiệu lực ngay');
    final sent = api.puts.single;
    expect(sent['baseVersion'], '2026-11-14T13:30:00.000Z');
    expect((sent['days'] as List)[3], {
      'date': '2026-11-19',
      'morning': true,
      'afternoon': false,
      'note': 'Về trước 17:00',
    });
    expect(controller.dirty, isFalse);
    expect(controller.week!.version, '2026-11-15T02:10:00.000Z');
  });

  test('"Chọn cả tuần" chỉ đổi ngày chưa khóa; "Nghỉ cả tuần" không bỏ ca có đơn', () async {
    api.weeks['2026-11-16'] = weekJson(lockedDays: 1, shifts: List.generate(7, (_) => [false, false]));
    await controller.load();
    controller.fillAll(true);
    expect(controller.week!.days[0].morning, isFalse);
    expect(controller.week!.days.skip(1).every((day) => day.morning && day.afternoon), isTrue);
    controller.fillAll(false);
    expect(controller.week!.days[2].afternoon, isTrue);
    expect(controller.week!.days[3].morning, isFalse);
  });

  test('máy chủ báo SCHEDULE_STALE thì tải lại và báo; lỗi khác hiện lời máy chủ', () async {
    await controller.load();
    controller.toggle('2026-11-20', Shift.morning);
    api.putError = const ApiException('SCHEDULE_STALE', 'Quản lý vừa sửa lịch, xem lại rồi gửi', 409);
    api.weeks['2026-11-16'] = weekJson(version: '2026-11-15T01:00:00.000Z');
    expect(await controller.send(), 'Quản lý vừa sửa lịch, xem lại rồi gửi');
    expect(controller.week!.version, '2026-11-15T01:00:00.000Z');
    expect(controller.dirty, isFalse);
    api.putError = const ApiException('DAY_LOCKED', 'Ngày đã khóa, muốn đổi hãy báo quản lý', 409);
    controller.toggle('2026-11-20', Shift.morning);
    expect(await controller.send(), 'Ngày đã khóa, muốn đổi hãy báo quản lý');
  });

  test('mất mạng: xem bản lưu kèm giờ; gửi báo cần có mạng; chưa từng tải thì báo lỗi', () async {
    api.offline = true;
    await controller.load();
    expect(controller.week, isNull);
    expect(controller.error, isA<ConnectionException>());
    api.offline = false;
    await controller.load();
    api.offline = true;
    await controller.load();
    expect(controller.offlineAt, DateTime.utc(2026, 11, 15, 2, 5));
    controller.toggle('2026-11-20', Shift.morning);
    expect(await controller.send(), 'Cần có mạng để gửi lịch');
  });
}
