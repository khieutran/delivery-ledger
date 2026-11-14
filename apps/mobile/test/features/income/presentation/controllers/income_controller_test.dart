import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:so_giao_hang/features/income/data/income_cache.dart';
import 'package:so_giao_hang/features/income/data/income_repository.dart';
import 'package:so_giao_hang/features/income/presentation/controllers/income_controller.dart';
import 'package:so_giao_hang_core/so_giao_hang_core.dart';

/// Máy chủ giả: ghi lại các lần gọi, có thể giả mất mạng.
class FakeIncome implements IncomeRepository {
  bool offline = false;
  final days = <String>[];
  final months = <String>[];

  @override
  ApiClient get api => throw UnimplementedError();
  @override
  String? Function() get token =>
      () => null;

  @override
  Future<Map<String, dynamic>> day(String day) async {
    days.add(day);
    if (offline) throw const ConnectionException();
    return {'day': day, 'wageVnd': 231000, 'pending': true, 'orders': [], 'shifts': []};
  }

  @override
  Future<Map<String, dynamic>> month(String month) async {
    months.add(month);
    if (offline) throw const ConnectionException();
    return {'month': month, 'wageVnd': 740000, 'days': [], 'shifts': []};
  }
}

void main() {
  late Box<dynamic> box;
  late FakeIncome api;
  // 18:30 ngày 12/11 giờ UTC = 01:30 ngày 13/11 giờ Việt Nam.
  DateTime clock = DateTime.utc(2026, 11, 12, 18, 30);
  IncomeController controller() => IncomeController(
    repository: api,
    cache: IncomeCache(box, now: () => clock),
    now: () => clock,
  );

  setUp(() async {
    box = await Hive.openBox<dynamic>('income_controller_test', bytes: Uint8List(0));
    api = FakeIncome();
    clock = DateTime.utc(2026, 11, 12, 18, 30);
  });
  tearDown(() => box.close());

  test('hôm nay theo giờ Việt Nam, không theo múi giờ của máy', () async {
    final c = controller();
    expect(c.today, DateTime(2026, 11, 13));
    expect(c.selectedMonth, DateTime(2026, 11));
    await c.loadDay();
    expect(api.days, ['2026-11-13']);
    expect(c.day!.wageVnd, 231000);
    expect(c.dayOfflineAt, isNull);
  });

  test('mất mạng: hiện bản đã tải gần nhất kèm giờ tải; chưa có bản lưu thì báo lỗi', () async {
    final c = controller();
    await c.loadMonth();
    api.offline = true;
    clock = clock.add(const Duration(hours: 2));
    await c.loadMonth();
    expect(c.month!.wageVnd, 740000);
    expect(c.monthOfflineAt, DateTime.utc(2026, 11, 12, 18, 30));
    await c.moveDay(-1);
    expect(c.day, isNull);
    expect(c.dayError, contains('Chưa có mạng'));
  });

  test('lùi tiến ngày và tháng, không quá hôm nay và tháng hiện tại', () async {
    final c = controller();
    expect(c.canNextDay, isFalse);
    await c.moveDay(1);
    expect(api.days, isEmpty);
    await c.moveDay(-1);
    expect(c.selectedDay, DateTime(2026, 11, 12));
    expect(c.canNextDay, isTrue);
    await c.openMonth(2026, 12);
    expect(api.months, isEmpty);
    await c.openMonth(2026, 10);
    expect(api.months, ['2026-10']);
    expect(c.canNextMonth, isTrue);
    await c.openDay(DateTime(2026, 10, 5));
    expect(api.days.last, '2026-10-05');
  });
}
